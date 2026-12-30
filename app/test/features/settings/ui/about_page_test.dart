// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/settings/data/app_version_repository.dart';
import 'package:minusic/features/settings/ui/about_page.dart';
import 'package:minusic/l10n/app_localizations.dart';

class _FakeVersionRepo implements AppVersionRepository {
  _FakeVersionRepo(this.value);
  final String? value;
  @override
  Future<String?> readVersionLabel() async => value;
}

void main() {
  testWidgets('AboutPage shows repository version and license button works', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appVersionRepositoryProvider.overrideWithValue(_FakeVersionRepo('0.2.0+7'))],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: AboutPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('版本 0.2.0+7'), findsOneWidget);
    expect(find.textContaining('0.2.0+4'), findsNothing);

    await tester.tap(find.text('第三方许可'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets('AboutPage falls back to bundled version when platform returns null', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appVersionRepositoryProvider.overrideWithValue(_FakeVersionRepo(null))],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: AboutPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('版本 0.2.0+4'), findsOneWidget);
  });

  testWidgets('AboutPage uses 32dp bottom padding', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appVersionRepositoryProvider.overrideWithValue(_FakeVersionRepo(null))],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: AboutPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = tester.widget<ListView>(find.byType(ListView));
    expect((list.padding! as EdgeInsets).bottom, 32);
  });
}
