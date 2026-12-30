import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/app.dart';

void main() {
  const supported = [Locale('en'), Locale('zh')];

  test(
    'any zh incl. TW/HK/MO and explicit Hant resolves to Simplified (no Traditional option)',
    () {
      for (final locale in [
        const Locale('zh', 'TW'),
        const Locale('zh', 'HK'),
        const Locale('zh', 'MO'),
        const Locale('zh', 'CN'),
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      ]) {
        final resolved = resolveAppLocale(locale, supported);
        expect(resolved, const Locale('zh'), reason: '$locale');
      }
    },
  );

  test('English maps to en and unsupported language falls back to English', () {
    expect(resolveAppLocale(const Locale('en', 'US'), supported), const Locale('en'));
    expect(resolveAppLocale(const Locale('ja', 'JP'), supported), const Locale('en'));
    expect(resolveAppLocale(null, supported), const Locale('en'));
  });
}
