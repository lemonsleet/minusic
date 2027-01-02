import 'package:drift/native.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/app.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/onboarding/data/permission_repository.dart';

class DeniedPermissionRepository implements AudioPermissionRepository {
  @override
  Future<PermissionSnapshot> status() async =>
      const PermissionSnapshot(AudioPermissionStatus.denied);

  @override
  Future<PermissionSnapshot> request() async =>
      const PermissionSnapshot(AudioPermissionStatus.denied);

  @override
  Future<bool> openSystemSettings() async => true;
}

void main() {
  testWidgets('app starts with the Chinese permission recovery page', (tester) async {
    final database = AppDatabase.forTest(NativeDatabase.memory());
    addTearDown(database.close);

    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          audioPermissionRepositoryProvider.overrideWithValue(DeniedPermissionRepository()),
        ],
        child: const MinusicApp(localeOverride: Locale('zh')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('minusic'), findsOneWidget);
    expect(find.text('让本地音乐重新开始'), findsOneWidget);
    expect(find.text('允许访问音频'), findsOneWidget);

    final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
    expect(container.read(appDatabaseProvider), same(database));

    final overlayRegion = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byKey(const Key('app-status-bar-style')),
    );
    final background = Theme.of(tester.element(find.byType(Scaffold)))
        .extension<AppColors>()!
        .background;
    expect(overlayRegion.value, statusBarStyleForBackground(background));
  });
}
