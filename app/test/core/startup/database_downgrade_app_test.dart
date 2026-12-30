// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/startup/database_downgrade_app.dart';
import 'package:minusic/ui/icons.dart';

void main() {
  testWidgets('downgrade prompt explains and warns against uninstalling', (tester) async {
    await tester.pumpWidget(
      const DatabaseDowngradeApp(
        error: DatabaseDowngradeException(databaseVersion: 10, appVersion: 9),
        localeOverride: Locale('zh'),
      ),
    );
    expect(find.text('曲库数据版本较新'), findsOneWidget);
    expect(find.textContaining('请勿卸载应用'), findsOneWidget);
    expect(find.textContaining('数据版本 10'), findsOneWidget);
    expect(find.byIcon(Icons.system_update_alt_rounded), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is MinusicIcon && widget.icon == MinusicIcons.download && widget.size == 40,
      ),
      findsOneWidget,
    );
  });

  testWidgets('downgrade prompt renders English title and body with localeOverride en', (
    tester,
  ) async {
    await tester.pumpWidget(
      const DatabaseDowngradeApp(
        error: DatabaseDowngradeException(databaseVersion: 10, appVersion: 9),
        localeOverride: Locale('en'),
      ),
    );
    expect(find.text('Library database is from a newer version'), findsOneWidget);
    expect(find.textContaining('data version 10'), findsOneWidget);
    expect(find.textContaining('Do not uninstall the app'), findsOneWidget);
  });
}
