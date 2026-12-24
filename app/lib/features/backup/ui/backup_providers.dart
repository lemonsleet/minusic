import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/features/backup/data/backup_file_gateway.dart';
import 'package:minusic/features/backup/data/backup_repository.dart';
import 'package:minusic/features/backup/data/method_channel_backup_file_gateway.dart';
import 'package:minusic/features/backup/domain/backup_service.dart';

final backupFileGatewayProvider = Provider<BackupFileGateway>(
  (ref) => MethodChannelBackupFileGateway(),
);

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => DriftBackupRepository(
    database: ref.watch(appDatabaseProvider),
    gateway: ref.watch(backupFileGatewayProvider),
  ),
);

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(repository: ref.watch(backupRepositoryProvider)),
);
