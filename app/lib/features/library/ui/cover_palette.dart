import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';

/// Four full-screen gradient stops matching prototype cTop / cHero / cMid / cBtm
/// (L=30% / 24% / 19% / 13%, saturation clamped to 36%-48%).
const List<Color> defaultAlbumPalette = [
  Color(0xFF35545E),
  Color(0xFF27414B),
  Color(0xFF1E353E),
  Color(0xFF14252C),
];

final Map<String, Future<List<Color>>> _paletteCache = <String, Future<List<Color>>>{};

Future<List<Color>> coverPaletteFor(String? artworkPath) {
  if (artworkPath == null || artworkPath.isEmpty) {
    return Future<List<Color>>.value(defaultAlbumPalette);
  }
  return _paletteCache.putIfAbsent(artworkPath, () async {
    try {
      return await _extractPalette(artworkPath).timeout(const Duration(seconds: 3));
    } catch (_) {
      return defaultAlbumPalette;
    }
  });
}

Future<List<Color>> _extractPalette(String path) async {
  final bytes = await File(path).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: 32, targetHeight: 32);
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
  frame.image.dispose();
  codec.dispose();
  final raw = data?.buffer.asUint8List();
  if (raw == null || raw.isEmpty) return defaultAlbumPalette;

  final bins = List<double>.filled(24, 0);
  var weightSum = 0.0;
  var satSum = 0.0;
  for (var i = 0; i + 3 < raw.length; i += 4) {
    final a = raw[i + 3];
    if (a < 32) continue;
    final r = raw[i] / 255, g = raw[i + 1] / 255, b = raw[i + 2] / 255;
    final maxC = math.max(r, math.max(g, b));
    final minC = math.min(r, math.min(g, b));
    final delta = maxC - minC;
    if (delta < 0.03) continue;
    final l = (maxC + minC) / 2;
    final s = l > 0.5 ? delta / (2 - maxC - minC) : delta / (maxC + minC);
    double h;
    if (maxC == r) {
      h = ((g - b) / delta) % 6;
    } else if (maxC == g) {
      h = (b - r) / delta + 2;
    } else {
      h = (r - g) / delta + 4;
    }
    h = h * 60;
    if (h < 0) h += 360;
    final w = s * (a / 255);
    bins[(h ~/ 15).clamp(0, 23)] += w;
    weightSum += w;
    satSum += s * w;
  }
  if (weightSum <= 0.0001) return defaultAlbumPalette;
  var bestBin = 0;
  var bestVal = bins[0];
  for (var i = 1; i < bins.length; i++) {
    if (bins[i] > bestVal) {
      bestVal = bins[i];
      bestBin = i;
    }
  }
  var sinSum = 0.0, cosSum = 0.0;
  for (var i = 0; i + 3 < raw.length; i += 4) {
    final a = raw[i + 3];
    if (a < 32) continue;
    final c = HSLColor.fromColor(Color.fromARGB(255, raw[i], raw[i + 1], raw[i + 2]));
    final diff = (c.hue - (bestBin * 15 + 7.5)).abs();
    final wrapDiff = diff > 180 ? 360 - diff : diff;
    if (wrapDiff <= 12) {
      final rad = c.hue * math.pi / 180;
      final w = c.saturation * (a / 255);
      sinSum += math.sin(rad) * w;
      cosSum += math.cos(rad) * w;
    }
  }
  final hue = (math.atan2(sinSum, cosSum) * 180 / math.pi + 360) % 360;
  final avgSat = (satSum / weightSum).clamp(0.36, 0.48).toDouble();
  final cHero = ensureAccentContrast(
    HSLColor.fromAHSL(1, hue, avgSat, 0.24).toColor(),
    Colors.white,
    6.5,
  );
  return List<Color>.unmodifiable([
    HSLColor.fromAHSL(1, hue, avgSat, 0.30).toColor(),
    cHero,
    HSLColor.fromAHSL(1, hue, (avgSat - 0.04).clamp(0.32, 1.0).toDouble(), 0.19).toColor(),
    HSLColor.fromAHSL(1, hue, (avgSat - 0.08).clamp(0.30, 1.0).toDouble(), 0.13).toColor(),
  ]);
}
