import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract interface class AppVersionRepository {
  Future<String?> readVersionLabel();
}

class MethodChannelAppVersionRepository implements AppVersionRepository {
  const MethodChannelAppVersionRepository({MethodChannel? channel})
    : _channel = channel ?? _defaultChannel;

  static const _defaultChannel = MethodChannel('system_permissions');
  final MethodChannel _channel;

  @override
  Future<String?> readVersionLabel() async {
    try {
      final info = await _channel.invokeMapMethod<String, Object?>('getAppVersion');
      final name = info?['versionName'];
      final code = info?['versionCode'];
      if (name is String && name.isNotEmpty && code is int) return '$name+$code';
      return null;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

final appVersionRepositoryProvider = Provider<AppVersionRepository>(
  (ref) => MethodChannelAppVersionRepository(),
);
