import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/l10n/app_localizations.dart';

void main() {
  test('Chinese is supported in the initial ARB setup', () {
    expect(AppLocalizations.delegate.isSupported(const Locale('zh')), isTrue);
  });
}
