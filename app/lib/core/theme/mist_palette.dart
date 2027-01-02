part of 'app_theme.dart';

/// C review palette. Only page and card paints use these colors; overlays
/// retain their own solid surface tokens.
@immutable
class MistPalette {
  const MistPalette(this.top, this.bottom, this.primary, this.haze, this.card);

  final Color top;
  final Color bottom;
  final Color primary;
  final Color haze;
  final Color card;

  factory MistPalette.fromAccent(Color accent, bool dark) {
    final hue = switch (accent.toARGB32()) {
      0xFF9D2933 => 20.0,
      0xFFA45507 => 57.0,
      0xFF89660D => 86.0,
      0xFF4F6B45 => 138.0,
      0xFF206864 => 190.0,
      0xFF065279 => 240.0,
      0xFF5F4B8B => 305.0,
      _ => HSLColor.fromColor(accent).hue,
    };
    return MistPalette(
      _tone(dark ? .254 : .953, dark ? .019 : .018, hue),
      _tone(dark ? .229 : .977, .009, hue + 18),
      _tone(dark ? .50 : .819, dark ? .072 : .067, hue).withValues(alpha: dark ? .28 : .42),
      _tone(dark ? .429 : .86, .045, hue + 33).withValues(alpha: dark ? .24 : .38),
      Colors.white.withValues(alpha: dark ? .05 : .62),
    );
  }

  // OKLCH to sRGB, matching the review's CSS tones.
  static Color _tone(double light, double chroma, double hue) {
    final angle = hue * math.pi / 180;
    final a = chroma * math.cos(angle);
    final b = chroma * math.sin(angle);
    double cube(double x) => x * x * x;
    final l = cube(light + .3963377774 * a + .2158037573 * b);
    final m = cube(light - .1055613458 * a - .0638541728 * b);
    final s = cube(light - .0894841775 * a - 1.2914855480 * b);
    int channel(double x) {
      final srgb = x <= .0031308 ? 12.92 * x : 1.055 * math.pow(x, 1 / 2.4) - .055;
      return (255 * srgb.clamp(0, 1)).round();
    }

    return Color.fromARGB(
      255,
      channel(4.0767416621 * l - 3.3077115913 * m + .2309699292 * s),
      channel(-1.2684380046 * l + 2.6097574011 * m - .3413193965 * s),
      channel(-.0041960863 * l - .7034186147 * m + 1.7076147010 * s),
    );
  }

  MistPalette lerp(MistPalette other, double t) => MistPalette(
    Color.lerp(top, other.top, t)!,
    Color.lerp(bottom, other.bottom, t)!,
    Color.lerp(primary, other.primary, t)!,
    Color.lerp(haze, other.haze, t)!,
    Color.lerp(card, other.card, t)!,
  );

  // Strongest glow over the top stop bounds the page's contrast against text.
  Color get strong => Color.alphaBlend(primary, top);
  Color get onCard => Color.alphaBlend(card, strong);

  bool get needsOutline => [
    top,
    bottom,
    strong,
    Color.alphaBlend(haze, bottom),
  ].any((bg) => colorContrastRatio(Color.alphaBlend(card, bg), bg) < 1.15);

  Color secondaryFill(AppColors colors, {required bool insideCard, required bool dark}) {
    final bg = insideCard ? onCard : strong;
    final soft = colors.accentSoft;
    final start = (_relativeLuminance(soft) > _relativeLuminance(bg)) == dark ? soft : bg;
    final end = dark ? colors.accentFg : colors.accent;
    if (colorContrastRatio(start, bg) >= 1.31) return start;
    var low = 0.0;
    var high = 1.0;
    for (var i = 0; i < 9; i++) {
      final mid = (low + high) / 2;
      if (colorContrastRatio(Color.lerp(start, end, mid)!, bg) >= 1.31) {
        high = mid;
      } else {
        low = mid;
      }
    }
    return Color.lerp(start, end, high)!;
  }
}
