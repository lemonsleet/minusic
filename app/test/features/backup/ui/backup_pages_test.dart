import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/backup/data/backup_file_gateway.dart';
import 'package:minusic/features/backup/ui/backup_page.dart';
import 'package:minusic/features/backup/ui/restore_page.dart';
import 'package:minusic/features/backup/ui/backup_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';

import '../../library/fixtures.dart';

class _Gateway implements BackupFileGateway {
  var cancel = false;
  var fail = false;
  final docs = <String, String>{};
  String? pickedUri;
  @override
  Future<String?> pickDocument() async => pickedUri;
  @override
  Future<String> readDocument(String uri) async => docs[uri]!;
  @override
  Future<String?> createDocument(String fileName, String contents) async {
    if (fail) throw StateError('disk full');
    if (cancel) return null;
    docs[fileName] = contents;
    return fileName;
  }
}

Future<ProviderContainer> _pump(
  WidgetTester tester,
  AppDatabase db,
  _Gateway gateway,
  Widget page,
) async {
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      backupFileGatewayProvider.overrideWithValue(gateway),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: page),
      ),
    ),
  );
  await tester.pump();
  return container;
}

void main() {
  late AppDatabase db;
  late _Gateway gateway;

  setUp(() async {
    db = AppDatabase.forTest(NativeDatabase.memory());
    gateway = _Gateway();
  });
  tearDown(() async => db.close());

  testWidgets('export writes the document and shows inline success', (tester) async {
    await _pump(tester, db, gateway, const BackupPage());
    await tester.tap(find.text('导出备份'));
    await tester.pumpAndSettle();
    expect(gateway.docs.keys.where((k) => k.startsWith('minusic-')), isNotEmpty);
    expect(find.text('已导出备份'), findsOneWidget);
  });

  testWidgets('restore previews and replaces user data through the real stack', (tester) async {
    await db.libraryDao.upsertAudio(scannedAudio());
    await db.favoriteDao.setFavorite('recording-1', true);
    await _pump(tester, db, gateway, const BackupPage());
    await tester.tap(find.text('导出备份'));
    await tester.pumpAndSettle();
    final backupUri = gateway.docs.keys.first;
    await db.delete(db.favorites).go();
    expect(await db.favoriteDao.isFavorite('recording-1'), isFalse);

    gateway.pickedUri = backupUri;
    await _pump(tester, db, gateway, const RestorePage());
    await tester.tap(find.text('选择备份文件'));
    await tester.pumpAndSettle();
    expect(find.text('恢复预览'), findsOneWidget);

    await tester.tap(find.text('先备份当前数据并继续'));
    await tester.pumpAndSettle();
    expect(find.text('已恢复，原数据已安全备份'), findsOneWidget);
    expect(await db.favoriteDao.isFavorite('recording-1'), isTrue);
  });

  testWidgets('export cancel and failure show inline feedback', (tester) async {
    gateway.cancel = true;
    await _pump(tester, db, gateway, const BackupPage());
    await tester.tap(find.text('导出备份'));
    await tester.pumpAndSettle();
    expect(find.text('已取消'), findsOneWidget);

    gateway.cancel = false;
    gateway.fail = true;
    await tester.tap(find.text('导出备份'));
    await tester.pumpAndSettle();
    expect(find.text('备份失败，请重试'), findsOneWidget);
  });
}
