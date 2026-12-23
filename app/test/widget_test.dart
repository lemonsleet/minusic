import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/app.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';

void main() {
  testWidgets('app starts with the Chinese bootstrap page', (tester) async {
    final database = AppDatabase.forTest(NativeDatabase.memory());
    addTearDown(database.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
        child: const MinusicApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('minusic'), findsOneWidget);
    expect(find.text('工程骨架已就绪'), findsOneWidget);

    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
    expect(container.read(appDatabaseProvider), same(database));
  });
}
