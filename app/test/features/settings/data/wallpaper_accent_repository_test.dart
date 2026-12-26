// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/settings/data/wallpaper_accent_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test_wallpaper_accent');

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    );
  });

  test('reads platform color and normalizes white contrast >=4.5', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        expect(call.method, 'getWallpaperAccentColor');
        return 0xFFFFFF00;
      },
    );
    const repo = MethodChannelWallpaperAccentRepository(channel: channel);
    final value = await repo.readNormalizedAccentColor();
    expect(value, isNotNull);
    expect(colorContrastRatio(Color(value!), Colors.white), greaterThanOrEqualTo(4.5));
  });

  test('returns null on PlatformException or null payload', () async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'unavailable');
    });
    const repo = MethodChannelWallpaperAccentRepository(channel: channel);
    expect(await repo.readNormalizedAccentColor(), isNull);

    messenger.setMockMethodCallHandler(channel, (call) async => null);
    expect(await repo.readNormalizedAccentColor(), isNull);
  });
}
