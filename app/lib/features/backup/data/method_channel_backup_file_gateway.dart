import 'package:flutter/services.dart';
import 'package:minusic/features/backup/data/backup_file_gateway.dart';

/// A typed failure from the Android document bridge (I/O, oversized, etc.).
class BackupDocumentFailure implements Exception {
  const BackupDocumentFailure(this.code, this.reason);
  final String code;
  final String reason;
  @override
  String toString() => 'BackupDocumentFailure($code): $reason';
}

/// SAF document I/O via the shared library MethodChannel. No domain logic here;
/// it only forwards and maps platform errors (AGENTS.md 4.3).
class MethodChannelBackupFileGateway implements BackupFileGateway {
  MethodChannelBackupFileGateway({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('local_music/library');

  final MethodChannel _channel;

  @override
  Future<String?> pickDocument() async {
    try {
      return await _channel.invokeMethod<String>('pickBackupDocument');
    } on PlatformException catch (error) {
      throw BackupDocumentFailure(error.code, error.message ?? 'document pick failed');
    }
  }

  @override
  Future<String?> createDocument(String fileName, String contents) async {
    try {
      return await _channel.invokeMethod<String>('createBackupDocument', {
        'fileName': fileName,
        'contents': contents,
      });
    } on PlatformException catch (error) {
      throw BackupDocumentFailure(error.code, error.message ?? 'document write failed');
    }
  }

  @override
  Future<String> readDocument(String uri) async {
    try {
      return await _channel.invokeMethod<String>('readBackupDocument', {'uri': uri}) ?? '';
    } on PlatformException catch (error) {
      throw BackupDocumentFailure(error.code, error.message ?? 'document read failed');
    }
  }
}
