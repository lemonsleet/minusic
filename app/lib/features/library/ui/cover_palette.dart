import 'dart:io';
import 'dart:ui' as ui;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';

const List<Color> defaultAlbumPalette = [Color(0xFF2B4E5B), Color(0xFF1F3B47), Color(0xFF152A34)];

final Map<String, Future<List<Color>>> _paletteCache = <String, Future<List<Color>>>{};

/// Extracts the album cover average hue into three dark gradient stops
/// (cHero / cMid / cBtm). Every stop is normalized so white text keeps >=5.5:1
/// contrast along the entire background gradient (DESIGN.md:175).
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
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: 16, targetHeight: 16);
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
  frame.image.dispose();
  codec.dispose();
  final raw = data?.buffer.asUint8List();
  if (raw == null || raw.isEmpty) return defaultAlbumPalette;

  var r = 0;
  var g = 0;
  var b = 0;
  var count = 0;
  for (var i = 0; i + 3 < raw.length; i += 4) {
    if (raw[i + 3] < 32) continue;
    r += raw[i];
    g += raw[i + 1];
    b += raw[i + 2];
    count++;
  }
  if (count == 0) return defaultAlbumPalette;
  final avg = Color.fromARGB(255, r ~/ count, g ~/ count, b ~/ count);
  final hsl = HSLColor.fromColor(avg);
  final hue = hsl.hue;
  final saturation = hsl.saturation.clamp(0.28, 0.55);
  final stops = <Color>[];
  for (final lightness in <double>[0.32, 0.24, 0.16]) {
    final c = HSLColor.fromAHSL(1, hue, saturation, lightness).toColor();
    stops.add(ensureAccentContrast(c, Colors.white, 5.5));
  }
  return List<Color>.unmodifiable(stops);
}
