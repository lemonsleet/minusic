// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/app_overlay_host.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';
import 'package:minusic/shared/widgets/batch_genre_sheet.dart';

class FakeClassificationService implements ClassificationService {
  FakeClassificationService(this.ids);

  final List<String> ids;
  var failLoad = false;
  final failOn = <String>{};
  final unchangedOn = <String>{};

  @override
  Future<Set<String>> effectiveGenreIds(String trackId) async {
    if (failLoad) throw StateError('read failed');
    return const {};
  }

  @override
  Future<GenreEditResult> saveGenreOverrides(String trackId, Set<String> genreIds) async {
    if (failOn.contains(trackId)) throw StateError('write failed');
    return GenreEditResult(
      trackId: trackId,
      changed: !unchangedOn.contains(trackId),
      genreIds: genreIds.toList(),
    );
  }

  @override
  Stream<List<GenreSummary>> watchGenres() => Stream.value(const []);

  @override
  Stream<Set<String>> watchEffectiveGenreIds(String trackId) => Stream.value(const {});
}

Future<ProviderContainer> pumpBatch(WidgetTester tester, FakeClassificationService service) async {
  final container = ProviderContainer(
    overrides: [classificationServiceProvider.overrideWithValue(service)],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        locale: const Locale('zh'),
        builder: (context, child) => AppOverlayHost(child: child ?? const SizedBox.shrink()),
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showBatchGenrePicker(context, trackIds: service.ids),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('total write failure stays open with separate totals and retry', (tester) async {
    final service = FakeClassificationService(['a'])..failOn.add('a');
    await pumpBatch(tester, service);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(find.text('成功 0 项，未变 0 项，失败 1 项'), findsOneWidget);
    expect(find.text('保存'), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('partial failure reports changed unchanged and failed counts', (tester) async {
    final service = FakeClassificationService(['a', 'b', 'c'])
      ..unchangedOn.add('b')
      ..failOn.add('c');
    final container = await pumpBatch(tester, service);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(container.read(importantAlertProvider)?.message, '成功 1 项，未变 1 项，失败 1 项');
    expect(container.read(messageToastProvider), isNull);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('load failure exposes a working retry instead of spinning forever', (tester) async {
    final service = FakeClassificationService(['a'])..failLoad = true;
    await pumpBatch(tester, service);

    expect(find.text('分类信息加载失败，请重试'), findsOneWidget);
    service.failLoad = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('保存'), findsOneWidget);
  });
}
