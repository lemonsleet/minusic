import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/startup/database_downgrade_app.dart';

void main() {
  testWidgets('downgrade prompt explains and warns against uninstalling', (tester) async {
    await tester.pumpWidget(
      const DatabaseDowngradeApp(
        error: DatabaseDowngradeException(databaseVersion: 10, appVersion: 9),
      ),
    );
    expect(find.text('曲库数据版本较新'), findsOneWidget);
    expect(find.textContaining('请勿卸载应用'), findsOneWidget);
    expect(find.textContaining('数据版本 10'), findsOneWidget);
  });
}
