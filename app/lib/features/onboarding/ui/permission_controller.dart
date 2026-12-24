import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/onboarding/data/permission_repository.dart';

final permissionControllerProvider = NotifierProvider<PermissionController, PermissionSnapshot>(
  PermissionController.new,
);

class PermissionController extends Notifier<PermissionSnapshot> {
  bool _initialized = false;
  var _generation = 0;

  @override
  PermissionSnapshot build() =>
      const PermissionSnapshot(AudioPermissionStatus.undetermined, isResolving: true);

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    final generation = ++_generation;
    final repository = ref.read(audioPermissionRepositoryProvider);
    final current = await repository.status();
    if (generation != _generation) return;
    state = current;
    if (current.status == AudioPermissionStatus.undetermined) {
      state = current.copyWithResolving(true);
      final result = await repository.request();
      if (generation == _generation) state = result;
    }
  }

  Future<void> requestAgain() async {
    final generation = ++_generation;
    state = state.copyWithResolving(true);
    final result = await ref.read(audioPermissionRepositoryProvider).request();
    if (generation == _generation) state = result;
  }

  Future<void> refreshFromSystem() async {
    final generation = ++_generation;
    final result = await ref.read(audioPermissionRepositoryProvider).status();
    if (generation == _generation) state = result;
  }

  Future<void> openSettings() async {
    await ref.read(audioPermissionRepositoryProvider).openSystemSettings();
  }
}

extension on PermissionSnapshot {
  PermissionSnapshot copyWithResolving(bool resolving) =>
      PermissionSnapshot(status, isResolving: resolving);
}
