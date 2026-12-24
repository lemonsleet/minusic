import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:permission_handler/permission_handler.dart';

enum AudioPermissionStatus { undetermined, granted, denied, deniedPermanent }

class PermissionSnapshot {
  const PermissionSnapshot(this.status, {this.isResolving = false});

  final AudioPermissionStatus status;
  final bool isResolving;

  bool get canScan => status == AudioPermissionStatus.granted;
}

abstract interface class AudioPermissionRepository {
  Future<PermissionSnapshot> status();
  Future<PermissionSnapshot> request();
  Future<bool> openSystemSettings();
}

abstract interface class AudioPermissionGateway {
  Future<PermissionStatus> status();
  Future<PermissionStatus> request();
}

Permission permissionForAudioSdk(int sdkInt) =>
    sdkInt >= 33 ? Permission.audio : Permission.storage;

class PermissionHandlerGateway implements AudioPermissionGateway {
  PermissionHandlerGateway([MethodChannel? channel])
    : _channel = channel ?? const MethodChannel('system_permissions');

  final MethodChannel _channel;

  Future<Permission> _permission() async {
    final sdkInt = await _channel.invokeMethod<int>('getSdkInt') ?? 33;
    return permissionForAudioSdk(sdkInt);
  }

  @override
  Future<PermissionStatus> status() async => (await _permission()).status;

  @override
  Future<PermissionStatus> request() async => (await _permission()).request();
}

class PermissionHandlerAudioPermissionRepository implements AudioPermissionRepository {
  PermissionHandlerAudioPermissionRepository(this._database, {AudioPermissionGateway? gateway})
    : _gateway = gateway ?? PermissionHandlerGateway();

  static const _requestedKey = 'audio_permission_requested';
  final AppDatabase _database;
  final AudioPermissionGateway _gateway;

  @override
  Future<PermissionSnapshot> status() async {
    final status = await _gateway.status();
    if (_isGranted(status)) return const PermissionSnapshot(AudioPermissionStatus.granted);
    if (status.isPermanentlyDenied) {
      return const PermissionSnapshot(AudioPermissionStatus.deniedPermanent);
    }
    final requested = await _database.readSetting(_requestedKey);
    return PermissionSnapshot(
      requested == 'true' ? AudioPermissionStatus.denied : AudioPermissionStatus.undetermined,
    );
  }

  @override
  Future<PermissionSnapshot> request() async {
    final current = await status();
    if (current.status == AudioPermissionStatus.granted ||
        current.status == AudioPermissionStatus.deniedPermanent) {
      return current;
    }
    final result = await _gateway.request();
    await _database.saveSetting(_requestedKey, 'true');
    if (_isGranted(result)) return const PermissionSnapshot(AudioPermissionStatus.granted);
    if (result.isPermanentlyDenied) {
      return const PermissionSnapshot(AudioPermissionStatus.deniedPermanent);
    }
    return const PermissionSnapshot(AudioPermissionStatus.denied);
  }

  @override
  Future<bool> openSystemSettings() => openAppSettings();

  static bool _isGranted(PermissionStatus status) => status.isGranted || status.isLimited;
}

final audioPermissionRepositoryProvider = Provider<AudioPermissionRepository>(
  (ref) => PermissionHandlerAudioPermissionRepository(ref.watch(appDatabaseProvider)),
);
