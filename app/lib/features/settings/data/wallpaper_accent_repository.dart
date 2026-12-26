import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';

/// Reads the Android system wallpaper primary color through the platform
/// bridge so UI widgets never touch MethodChannel directly (AGENTS.md 4.3).
abstract interface class WallpaperAccentRepository {
  /// Returns a contrast-normalized accent ARGB value, or null when the
  /// platform color cannot be read (caller falls back to celadon).
  Future<int?> readNormalizedAccentColor();
}

class MethodChannelWallpaperAccentRepository implements WallpaperAccentRepository {
  const MethodChannelWallpaperAccentRepository({MethodChannel? channel})
    : _channel = channel ?? _defaultChannel;

  static const _defaultChannel = MethodChannel('system_permissions');
  final MethodChannel _channel;

  @override
  Future<int?> readNormalizedAccentColor() async {
    try {
      final raw = await _channel.invokeMethod<int>('getWallpaperAccentColor');
      if (raw == null) return null;
      return normalizeWallpaperAccentValue(raw);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

final wallpaperAccentRepositoryProvider = Provider<WallpaperAccentRepository>(
  (ref) => const MethodChannelWallpaperAccentRepository(),
);
