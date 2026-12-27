import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/app.dart';

void main() {
  const supported = [Locale('en'), Locale('zh')];

  test('zh-TW / zh-HK without scriptCode resolve to Traditional Chinese', () {
    for (final region in ['TW', 'HK', 'MO']) {
      final resolved = resolveAppLocale(Locale('zh', region), supported);
      expect(resolved.scriptCode, 'Hant', reason: region);
      expect(resolved.languageCode, 'zh');
    }
  });

  test('explicit zh_Hant stays Traditional and zh-CN stays Simplified', () {
    final hant = resolveAppLocale(
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      supported,
    );
    expect(hant.scriptCode, 'Hant');
    expect(resolveAppLocale(const Locale('zh', 'CN'), supported).languageCode, 'zh');
    expect(resolveAppLocale(const Locale('zh', 'CN'), supported).scriptCode, isNull);
  });

  test('English maps to en and unsupported language falls back to Chinese', () {
    expect(resolveAppLocale(const Locale('en', 'US'), supported), const Locale('en'));
    expect(resolveAppLocale(const Locale('ja', 'JP'), supported), const Locale('zh'));
    expect(resolveAppLocale(null, supported), const Locale('zh'));
  });
}
