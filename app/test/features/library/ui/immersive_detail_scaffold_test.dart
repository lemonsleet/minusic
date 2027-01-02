// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/ui/immersive_detail_scaffold.dart';
import 'package:minusic/l10n/app_localizations.dart';

void main() {
  testWidgets('immersive detail uses status bar icons readable on its palette', (tester) async {
    const palette = [Colors.white, Colors.grey, immersiveBottomBlack];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ImmersiveDetailPage(
          paletteFuture: Future.value(palette),
          tracks: const [],
          header: const SizedBox.shrink(),
          searchHint: 'Search',
          emptyMessage: 'Empty',
        ),
      ),
    );
    await tester.pump();

    final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find
          .descendant(
            of: find.byType(ImmersiveDetailPage),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .first,
    );
    expect(region.value, statusBarStyleForBackground(Colors.white));
    expect(region.value.statusBarIconBrightness, Brightness.dark);
  });
}
