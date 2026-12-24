import 'package:flutter/services.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:permission_handler/permission_handler.dart';

abstract interface class NotificationPermissionGateway {
  int get sdkInt;
  Future<PermissionStatus> status();
  Future<PermissionStatus> request();
}

class PermissionHandlerNotificationGateway implements NotificationPermissionGateway {
  PermissionHandlerNotificationGateway({required this.sdkInt});

  @override
  final int sdkInt;

  static Future<PermissionHandlerNotificationGateway> create({MethodChannel? channel}) async {
    final sdkInt =
        await (channel ?? const MethodChannel('system_permissions')).invokeMethod<int>(
          'getSdkInt',
        ) ??
        33;
    return PermissionHandlerNotificationGateway(sdkInt: sdkInt);
  }

  @override
  Future<PermissionStatus> status() => Permission.notification.status;

  @override
  Future<PermissionStatus> request() => Permission.notification.request();
}

abstract interface class NotificationRequestStore {
  Future<bool> wasRequested();
  Future<void> markRequested();
}

class DriftNotificationRequestStore implements NotificationRequestStore {
  DriftNotificationRequestStore(this._database);

  static const _key = 'notification_permission_requested';
  final AppDatabase _database;

  @override
  Future<bool> wasRequested() async => (await _database.readSetting(_key)) == 'true';

  @override
  Future<void> markRequested() => _database.saveSetting(_key, 'true');
}

class NotificationPermissionRepository implements PlaybackNotificationPermission {
  NotificationPermissionRepository({
    required NotificationPermissionGateway gateway,
    required NotificationRequestStore store,
  }) : _gateway = gateway,
       _store = store;

  final NotificationPermissionGateway _gateway;
  final NotificationRequestStore _store;
  Future<bool>? _inFlight;

  @override
  Future<bool> ensureForPlayback() {
    final pending = _inFlight;
    if (pending != null) return pending;
    final future = _ensure();
    _inFlight = future;
    return future.whenComplete(() {
      if (identical(_inFlight, future)) _inFlight = null;
    });
  }

  Future<bool> _ensure() async {
    try {
      if (_gateway.sdkInt < 33) return true;
      final current = await _gateway.status();
      if (_granted(current)) return true;
      if (await _store.wasRequested()) return false;
      final result = await _gateway.request();
      await _store.markRequested();
      return _granted(result);
    } catch (_) {
      return false;
    }
  }

  bool _granted(PermissionStatus status) => status.isGranted || status.isLimited;
}
