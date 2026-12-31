#include <flutter/runtime_effect.glsl>

precision highp float;

uniform float u_intro;
uniform float u_intensity;
uniform vec2 u_canvasSize;
uniform vec2 u_ringCenter;
uniform float u_ringScale;
uniform vec2 u_texSize;
uniform float u_refraction;
uniform float u_dispersion;
uniform float u_iridescence;
uniform float u_glow;
uniform float u_bgMode;
uniform float u_hasTexture;
uniform vec4 u_gradTopColor;
uniform vec4 u_gradMidColor;
uniform vec4 u_gradBotColor;
uniform vec2 u_gradRange;
uniform vec2 u_bgOffsetPx;
uniform vec2 u_bgRectSize;
uniform float u_ringGlobalY;
uniform float u_bgMixMax;
uniform float u_particleDensity;
uniform float u_progress;

// Precomputed once per painted frame in Dart (eliminates per-pixel time trig).
uniform vec4 u_lobes1;     // (phi1, phi2, phiBlue, phiViolet)
uniform vec4 u_lobes2;     // (phiShoulder, phiVioletLeft, phiPink, filmTimePhase)
uniform vec4 u_wobA;       // (A2cos, B2sin, A3cos, B3sin) standing-wave coefficients (incl waveAmp)
uniform vec4 u_wobB;       // (A5cos, B5sin, sin3TimeCoef, rMain)
uniform vec4 u_packet0;    // (rkBase, invWk, env, wobFactor)
uniform vec4 u_packet1;
uniform vec4 u_packet2;
uniform vec4 u_packet3;
uniform vec4 u_finePhase;  // (trainPhaseTime, rRingGlow, breath, dispPhase)
uniform float u_particleTime;
uniform vec2 u_particleDrift;
uniform vec4 u_half1; // normalized half-vector H1 (xyz) for light 1
uniform vec4 u_half2; // normalized half-vector H2 (xyz) for light 2

uniform sampler2D u_texture;

out vec4 fragColor;

const float PI = 3.14159265359;
const float TAU = 6.28318530718;
const float TRAIN_K = 196.34954085; // TAU / 0.032

float sq(float x) { return x * x; }

// Trigonometry-free hash (Dave Hoskins).
vec2 hash22(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.xx + p3.yz) * p3.zy);
}

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

// Rational Gaussian-like bell with matching FWHM, replacing exp(-0.5*z*z).
float lobeBell(float d, float w) {
  float z = d / w;
  float z2 = z * z;
  return 1.0 / (1.0 + 0.5 * z2 + 0.155 * z2 * z2);
}

float wrapDist(float a, float b) {
  return abs(mod(a - b + PI, TAU) - PI);
}

vec3 coolSpectrum(float s) {
  s = clamp(s, 0.0, 1.0) * 4.0;
  vec3 c0 = vec3(0.44, 0.91, 1.00);
  vec3 c1 = vec3(0.31, 0.66, 1.00);
  vec3 c2 = vec3(0.49, 0.43, 1.00);
  vec3 c3 = vec3(0.77, 0.44, 1.00);
  vec3 c4 = vec3(0.94, 0.49, 0.85);
  vec3 c = mix(c0, c1, smoothstep(0.0, 1.0, s));
  c = mix(c, c2, smoothstep(1.0, 2.0, s));
  c = mix(c, c3, smoothstep(2.0, 3.0, s));
  c = mix(c, c4, smoothstep(3.0, 4.0, s));
  return c;
}

// Smoothstep value and derivative w.r.t its normalized argument t.
void smoothStepVD(float x, float a, float b, out float val, out float deriv) {
  float t = clamp((x - a) / (b - a), 0.0, 1.0);
  val = t * t * (3.0 - 2.0 * t);
  deriv = 6.0 * t * (1.0 - t) / (b - a);
}

// Exact single-pass height + analytic Cartesian gradient (replaces 5 finite-difference evals).
// Returns vec4(H, crestBand, trainBand, domeBand).
vec4 evalField(vec2 p, out vec2 grad) {
  float r = max(length(p), 1e-4);
  vec2 er = p / r;
  vec2 et = vec2(-er.y, er.x);
  float ex = er.x;
  float ey = er.y;

  // Chebyshev angle harmonics without atan / trig calls.
  float c2 = ex * ex - ey * ey;
  float s2 = 2.0 * ex * ey;
  float c3 = ex * c2 - ey * s2;
  float s3 = ex * s2 + ey * c2;
  float c5 = c2 * c3 - s2 * s3;
  float s5 = s2 * c3 + c2 * s3;

  float wob = u_wobA.x * c2 + u_wobA.y * s2 + u_wobA.z * c3 + u_wobA.w * s3 +
              u_wobB.x * c5 + u_wobB.y * s5;
  float dwob = 2.0 * (-u_wobA.x * s2 + u_wobA.y * c2) +
               3.0 * (-u_wobA.z * s3 + u_wobA.w * c3) +
               5.0 * (-u_wobB.x * s5 + u_wobB.y * c5);

  // Local radius rr = r + wob; d(rr)/dr = 1, d(rr)/d(theta) = dwob.
  float rr = r + wob;
  float innerM, dInn, outerM, dOut;
  smoothStepVD(rr, 0.145, 0.245, innerM, dInn);
  float outRaw, dOutRaw;
  smoothStepVD(rr, 0.355, 0.438, outRaw, dOutRaw);
  outerM = 1.0 - outRaw;
  dOut = -dOutRaw;
  float M = innerM * outerM;
  float dM_drr = dInn * outerM + innerM * dOut;

  // Dome (1 exp total).
  float u = (rr - u_wobB.w) / 0.074;
  float dome = exp(-u * u * 1.45);
  float dDome_drr = dome * (-2.9 * u / 0.074);

  // Four Gaussian packets (4 exp total), exact analytic derivatives w.r.t r and theta.
  float crestSum = 0.0;
  float dCrest_dr = 0.0;
  float dCrest_dth = 0.0;
  for (int k = 0; k < 4; k++) {
    vec4 pk = (k == 0) ? u_packet0 : ((k == 1) ? u_packet1 : ((k == 2) ? u_packet2 : u_packet3));
    float rk = pk.x + wob * pk.w;
    float d = (r - rk) * pk.y;
    float e = exp(-d * d) * pk.z;
    crestSum += e;
    float de_dd = -2.0 * d * e;
    dCrest_dr += de_dd * pk.y;
    dCrest_dth += de_dd * (-dwob * pk.w * pk.y);
  }

  // Fine ripple train (1 cos + 1 sin total).
  float ph = TRAIN_K * rr + u_finePhase.x + u_wobB.z * s3;
  float cRaw = cos(ph);
  float sRaw = sin(ph);
  float c = 0.5 + 0.5 * cRaw;
  float trainRaw = c * c * c;
  float dTrain_dph = -1.5 * c * c * sRaw;
  float dPh_dth = TRAIN_K * dwob + u_wobB.z * 3.0 * c3;

  // S = 0.22*dome + 0.45*crestSum + 0.11*trainRaw; H = M*S.
  float S = 0.22 * dome + 0.45 * crestSum + 0.11 * trainRaw;
  float dS_dth = 0.45 * dCrest_dth + 0.11 * dTrain_dph * dPh_dth;
  float H = M * S;
  float dHdr = dM_drr * S + M * (0.22 * dDome_drr + 0.45 * dCrest_dr + 0.11 * dTrain_dph * TRAIN_K);
  float dHdth = (dM_drr * dwob) * S + M * dS_dth;

  grad = (dHdr * er) + ((dHdth / r) * et);

  float bandMask = M;
  float trainBand = trainRaw * bandMask * (0.30 + 0.70 * dome);
  return vec4(H, crestSum * bandMask, trainBand, dome * bandMask);
}

vec3 pageGradientAt(float globalY) {
  float tG = clamp((globalY - u_gradRange.x) / max(1.0, u_gradRange.y), 0.0, 1.0);
  if (tG <= 0.48) {
    return mix(u_gradTopColor.rgb, u_gradMidColor.rgb, tG / 0.48);
  }
  return mix(u_gradMidColor.rgb, u_gradBotColor.rgb, (tG - 0.48) / 0.52);
}

vec2 textureUV(vec2 bgUV) {
  vec2 sz = max(u_texSize, vec2(1.0));
  vec2 boxSz = max(u_bgRectSize, vec2(1.0));
  float s = max(boxSz.x / sz.x, boxSz.y / sz.y);
  vec2 uvScale = boxSz / (sz * s);
  vec2 uvOff = (1.0 - uvScale) * 0.5;
  vec2 outUV = uvOff + bgUV * uvScale;
  vec2 halfTexel = 1.0 / (sz * 2.0);
  return clamp(outUV, halfTexel, vec2(1.0) - halfTexel);
}

vec3 proceduralBackdrop(vec2 p) {
  float band = 0.5 + 0.5 * sin(p.x * 9.0 + p.y * 6.0 + 1.6 * sin(p.y * 5.0 - p.x * 3.0));
  float fine = 0.5 + 0.5 * sin(p.x * 42.0 - p.y * 31.0 + 3.0 * sin(p.y * 12.0));
  vec3 base = mix(vec3(0.07, 0.11, 0.18), vec3(0.24, 0.36, 0.52), band);
  base += vec3(0.16, 0.12, 0.18) * (fine * fine * fine);
  return base;
}

// Cheap star particles: bounding-box reject before any hash-heavy math; rational glow, no exp/sin.
vec3 starParticles(vec2 fragPx, float radialWeight, vec3 tintHint) {
  if (radialWeight < 0.002 || u_particleDensity < 0.01) return vec3(0.0);
  float cellSize = u_ringScale * 0.0235;
  vec2 gridPos = (fragPx - u_ringCenter) / cellSize;
  vec2 baseCell = floor(gridPos);
  vec3 acc = vec3(0.0);
  float scaleK = u_ringScale / 411.0;

  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      vec2 cell = baseCell + vec2(float(i), float(j));
      // Coarse reject: particle center always inside cell bounds + drift bound.
      vec2 cellMin = u_ringCenter + (cell + 0.12) * cellSize + u_particleDrift;
      vec2 dMin = abs(fragPx - (cellMin + vec2(0.38 * cellSize)));
      float maxRBound = cellSize * 0.56;
      if (dMin.x > maxRBound || dMin.y > maxRBound) continue;

      vec2 h = hash22(cell + 17.3);
      float h3 = hash12(cell * 1.7 + 41.9);
      if (h3 < 0.32 - 0.25 * (u_particleDensity - 1.0)) continue;

      vec2 pPosPx = u_ringCenter + (cell + 0.12 + 0.76 * h) * cellSize + u_particleDrift;
      vec2 dvec = fragPx - pPosPx;
      float r2 = dot(dvec, dvec);
      float h3sq = h3 * h3;
      float pr = (1.0 + 2.9 * h3sq) * scaleK;
      float maxDist = pr * 3.6;
      if (r2 > maxDist * maxDist) continue;

      float period = 2.2 + 2.6 * fract(h.x * 13.7 + h.y * 7.1);
      float life = fract(u_particleTime / period + fract(h.y * 31.7));
      float lifeEnv = smoothstep(0.0, 0.20, life) * (1.0 - smoothstep(0.62, 1.0, life));
      float tri = abs(fract(u_particleTime * (0.5 + h.x * 0.55) + h.y * 9.0) * 2.0 - 1.0);
      float shimmer = 0.72 + 0.28 * tri;
      float b = fract(h3 * 7.31);
      float bright = (0.22 + 0.78 * b * b) * lifeEnv * shimmer * u_particleDensity;
      if (bright < 0.01) continue;

      float w = 1.0 / (1.0 + r2 * (1.1 / (pr * pr)));
      float coreHalo = w * w;
      vec3 pCol = mix(vec3(0.88, 0.97, 1.0), tintHint, 0.25 + 0.35 * fract(h3 * 3.9));
      acc += pCol * coreHalo * bright;

      if (h3 > 0.98 && lifeEnv > 0.6) {
        float dx = abs(dvec.x);
        float dy = abs(dvec.y);
        float ax = 1.0 / (1.0 + dx / (pr * 0.26));
        float ay = 1.0 / (1.0 + dy / (pr * 0.26));
        float arm = (ax * ay * ay + ay * ax * ax) * 0.5;
        acc += vec3(0.85, 0.96, 1.0) * arm * 0.28 * lifeEnv;
      }
    }
  }
  return acc * radialWeight;
}

vec4 renderRing(vec2 fragPx) {
  vec2 p = (fragPx - u_ringCenter) / u_ringScale;
  float r = length(p);
  vec2 canvasUV = (fragPx + u_bgOffsetPx) / max(u_bgRectSize, vec2(1.0));
  float globalY = u_ringGlobalY + (fragPx.y - u_ringCenter.y);
  vec3 pageBg = pageGradientAt(globalY);

  bool hasTex = u_hasTexture > 0.5;
  vec3 bgBase = hasTex ? texture(u_texture, textureUV(canvasUV)).rgb
                       : (u_bgMode > 0.5 ? pageBg : proceduralBackdrop(p));

  if (r >= 0.440 || u_intensity <= 0.001) {
    return vec4(u_bgMode > 0.5 ? pageBg : bgBase, 1.0);
  }

  float coverVis = 1.0;
  if (u_bgMode > 0.5) {
    coverVis = hasTex ? u_bgMixMax * (1.0 - smoothstep(0.30, 0.438, r)) * u_intro : 1.0;
  }

  if (r < 0.132) {
    vec3 outBg = (u_bgMode > 0.5) ? mix(pageBg, bgBase, coverVis) : bgBase;
    return vec4(outBg, 1.0);
  }

  float th = atan(p.y, p.x);

  // 1. Exact analytic gradient in a single pass.
  vec2 grad;
  vec4 field = evalField(p, grad);
  float slopeLen = length(grad);

  float introOpt = smoothstep(0.0, 1.0, u_intro);
  float effectOuter = 1.0 - smoothstep(0.365, 0.438, r);
  float innerMask = smoothstep(0.145, 0.245, r);
  float outerMask = 1.0 - smoothstep(0.355, 0.438, r);

  float refrBase = u_bgMode > 0.5 ? 0.00138 : 0.00105;
  vec2 offsetP = -grad * refrBase * u_refraction * introOpt * effectOuter;
  vec2 offsetUV = offsetP * (u_ringScale / max(u_bgRectSize, vec2(1.0)));

  // 2. Position-dependent RGB chromatic dispersion.
  float dispLocal = u_dispersion * (0.50 + 0.85 * clamp(slopeLen / 14.0, 0.0, 1.0)) *
                    (0.88 + 0.24 * sin(u_finePhase.w + 3.0 * th + r * 18.0));
  vec2 offR = offsetUV * (1.0 - 0.42 * dispLocal);
  vec2 offG = offsetUV;
  vec2 offB = offsetUV * (1.0 + 0.42 * dispLocal);

  vec3 bgRefr;
  if (hasTex) {
    float cR = texture(u_texture, textureUV(canvasUV + offR)).r;
    float cG = texture(u_texture, textureUV(canvasUV + offG)).g;
    float cB = texture(u_texture, textureUV(canvasUV + offB)).b;
    bgRefr = vec3(cR, cG, cB);
  } else if (u_bgMode > 0.5) {
    bgRefr = pageBg;
  } else {
    vec2 offPScale = u_canvasSize / u_ringScale;
    bgRefr.r = proceduralBackdrop(p + offR * offPScale).r;
    bgRefr.g = proceduralBackdrop(p + offG * offPScale).g;
    bgRefr.b = proceduralBackdrop(p + offB * offPScale).b;
  }

  // 3. Fixed-direction illumination lobes (rational bell replacing exp).
  float d1 = wrapDist(th, u_lobes1.x);
  float d2 = wrapDist(th, u_lobes1.y);
  float dBlue = wrapDist(th, u_lobes1.z);
  float dViolet = wrapDist(th, u_lobes1.w);
  float dShoulder = wrapDist(th, u_lobes2.x);
  float dVioletLeft = wrapDist(th, u_lobes2.y);
  float dPink = wrapDist(th, u_lobes2.z);

  float g1 = lobeBell(d1, 0.27);
  float gShoulder = lobeBell(dShoulder, 0.46);
  float g2 = lobeBell(d2, 0.50);
  float gBlue = lobeBell(dBlue, 0.44);
  float gViolet = lobeBell(dViolet, 0.31);
  float gVioletLeft = lobeBell(dVioletLeft, 0.20);
  float gPink = lobeBell(dPink, 0.17);

  float gapBot = lobeBell(wrapDist(th, 1.693), 0.22);
  float gapTop = lobeBell(wrapDist(th, 4.60), 0.22);
  float gapDip = clamp(1.0 - 0.86 * gapBot - 0.88 * gapTop, 0.12, 1.0);
  float lumW = (0.13 + 0.88 * g1 + 0.46 * gShoulder + 0.68 * g2 +
                0.08 * gViolet + 0.22 * gVioletLeft) * gapDip * (1.0 - 0.34 * gBlue);

  float breath = u_finePhase.z;

  // 4. Fresnel and thin-film iridescence on the cool color arc.
  vec2 slope = grad * 0.15;
  vec3 N = normalize(vec3(-slope, 1.0));
  float fnz = 1.0 - clamp(N.z, 0.0, 1.0);
  float fres = fnz * fnz * fnz;
  float steep = clamp(slopeLen / 15.0, 0.0, 1.0);

  float filmRaw = field.x * 2.6 + slopeLen * 0.022 + u_progress * 0.12 - u_lobes2.w;
  float film = fract(filmRaw);
  float pingPong = 1.0 - abs(2.0 * film - 1.0);

  float sSpatial = (0.33 * g1 + 0.03 * g2 + 0.26 * gBlue * 0.6 + 0.66 * gViolet +
                    0.50 * gVioletLeft + 0.88 * gPink + 0.28 * 0.4) /
                   (g1 + g2 + gBlue * 0.6 + gViolet + gVioletLeft + gPink + 0.4);
  float sFinal = clamp(sSpatial + (pingPong - 0.5) * 0.36 * u_iridescence, 0.0, 1.0);
  vec3 irid = coolSpectrum(sFinal);
  float iridMix = clamp(0.32 + 0.58 * u_iridescence, 0.0, 1.0);
  vec3 reflTint = mix(vec3(0.36, 0.70, 1.0), irid, iridMix);

  // 5. Specular reflection (replace cos(L) computations via precomputed half-vector proxies).
  // Use analytic dot products in tangent plane from slope, avoiding normalize per light.
  float dotH1 = max(dot(N, u_half1.xyz), 0.0);
  float dotH2 = max(dot(N, u_half2.xyz), 0.0);
  float spec1 = pow(dotH1, 60.0) * (0.2 + 0.8 * g1);
  float spec2 = pow(dotH2, 50.0) * (0.2 + 0.8 * g2);
  float specSoft1 = pow(dotH1, 12.0) * 0.12;

  float meniscusIn = lobeBell(r - 0.198, 0.0054) * smoothstep(0.15, 0.195, r);
  float meniscusOut = lobeBell(r - 0.418, 0.0064) * (1.0 - smoothstep(0.415, 0.435, r));

  float ridgeBody = (field.y * 0.58 + field.z * 0.50 + field.w * 0.30) * outerMask;
  float trainCore = field.z * field.z * field.z;
  float filament = (field.y * field.y * 0.85 + trainCore * 0.70) * outerMask * innerMask;

  vec3 lightAdd = vec3(0.0);
  lightAdd += reflTint * ridgeBody * (0.26 + 0.85 * steep + 0.7 * fres) * lumW * breath * 0.72;
  lightAdd += vec3(0.34, 0.14, 0.78) * gViolet * (field.y * 0.9 + field.w * 0.7 + 0.18) * 0.48 * breath * gapDip;
  lightAdd += vec3(0.30, 0.14, 0.72) * gVioletLeft * (field.y * 0.9 + field.z * 0.5 + 0.15) * 0.85 * breath * gapDip;
  vec3 coreColor = mix(vec3(0.78, 0.95, 1.0), reflTint, 0.42);
  lightAdd += coreColor * filament * (0.35 + 1.05 * lumW) * 0.92 * breath;
  lightAdd += (vec3(0.88, 0.98, 1.0) * (spec1 + spec2) * 1.35 +
               reflTint * specSoft1) * innerMask * outerMask * (0.3 + 0.7 * lumW);
  lightAdd += vec3(0.62, 0.86, 1.0) * meniscusIn * (0.12 + 0.45 * lumW) * 0.42 * gapDip;
  lightAdd += vec3(0.25, 0.56, 1.0) * meniscusOut * (0.12 + 0.50 * lumW + 0.35 * gBlue) * 0.42 * gapDip;
  lightAdd += vec3(0.06, 0.30, 0.95) * gBlue * (field.w + field.y * 0.5) * 0.85 * breath * gapDip;

  float glowNear = lobeBell(r - u_finePhase.y, 0.11);
  float glowFar = 1.0 / (1.0 + sq(max(0.0, r - 0.22) / 0.065));
  vec3 glowCol = mix(vec3(0.20, 0.50, 1.0), reflTint, clamp(0.25 + 0.45 * u_iridescence, 0.0, 0.85));
  lightAdd += glowCol * (glowNear * 0.22 + glowFar * 0.10) * (0.10 + 0.90 * lumW) * u_glow * breath;

  float particleRadialW = (smoothstep(0.18, 0.26, r) * (1.0 - smoothstep(0.35, 0.432, r)) * 0.75 +
                           smoothstep(0.34, 0.39, r) * (1.0 - smoothstep(0.415, 0.432, r)) * 0.65) *
                          (0.30 + 0.70 * lumW);
  lightAdd += starParticles(fragPx, particleRadialW, reflTint);

  lightAdd = clamp(lightAdd * u_intensity * introOpt * effectOuter, vec3(0.0), vec3(0.98));

  float radialSlope = dot(grad, p / max(r, 0.001));
  float darkBand = clamp(-radialSlope * 0.032, 0.0, 1.0) * innerMask * outerMask *
                   (0.45 + 0.55 * lumW) * introOpt * u_intensity * effectOuter;

  float absorb = (0.24 + 0.44 * gBlue) * innerMask * outerMask * introOpt * effectOuter * (0.30 + 0.70 * gapDip);
  vec3 tintCol = mix(vec3(0.78, 0.94, 1.10), vec3(0.56, 0.80, 1.12), clamp(gBlue, 0.0, 1.0));
  vec3 glassTint = mix(vec3(1.0), tintCol, absorb);
  vec3 baseCol = (u_bgMode > 0.5) ? mix(pageBg, bgRefr, coverVis) : bgRefr;
  vec3 bgMod = baseCol * glassTint * mix(vec3(1.0), vec3(0.97, 1.0, 1.03), 0.5 * steep * u_intensity * introOpt);
  bgMod *= (1.0 - clamp(darkBand * 0.52, 0.0, 0.34));
  vec3 col = vec3(1.0) - (vec3(1.0) - clamp(bgMod, vec3(0.0), vec3(1.0))) * (vec3(1.0) - lightAdd);
  float hotAlpha = clamp((spec1 + spec2) * 0.42 + filament * 0.18 * lumW, 0.0, 0.8) *
                   innerMask * outerMask * introOpt * effectOuter * u_intensity;
  col = mix(col, vec3(0.95, 0.99, 1.0), clamp(hotAlpha, 0.0, 0.85));

  return vec4(col, 1.0);
}

void main() {
  fragColor = renderRing(FlutterFragCoord().xy);
}
