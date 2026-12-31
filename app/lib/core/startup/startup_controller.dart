import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/onboarding/data/permission_repository.dart';
import 'package:minusic/features/onboarding/ui/permission_controller.dart';

class StartupState {
  const StartupState({
    required this.permission,
    this.manualLibraryVisible = false,
    this.hasPersistedTracks = false,
  });

  final PermissionSnapshot permission;
  final bool manualLibraryVisible;
  final bool hasPersistedTracks;

  bool get showLibrary => permission.canScan || manualLibraryVisible || hasPersistedTracks;
  bool get isResolving =>
      permission.isResolving || permission.status == AudioPermissionStatus.undetermined;
}

final startupControllerProvider = NotifierProvider<StartupController, StartupState>(
  StartupController.new,
);

class StartupController extends Notifier<StartupState> {
  var _initialized = false;
  Timer? _reconcileTimer;

  @override
  StartupState build() {
    ref.onDispose(() => _reconcileTimer?.cancel());
    final permission = ref.watch(permissionControllerProvider);
    return StartupState(
      permission: permission,
      manualLibraryVisible: _manualLibraryVisible,
      hasPersistedTracks: ref.watch(hasTracksProvider).value ?? false,
    );
  }

  var _manualLibraryVisible = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    await ref.read(permissionControllerProvider.notifier).initialize();
  }

  Future<void> refreshAfterResume() async {
    await ref.read(permissionControllerProvider.notifier).refreshFromSystem();
  }

  Future<void> _initializeIndex(bool regranted) async {
    final indexed = await ref.read(mediaIndexProvider.future);
    if (!ref.mounted || !state.permission.canScan || (indexed && !regranted)) return;
    await ref.read(libraryControllerProvider.notifier).scanAll();
  }

  void onPermissionChanged(PermissionSnapshot? previous, PermissionSnapshot next) {
    if (next.canScan && previous?.canScan != true) {
      unawaited(
        _initializeIndex(previous != null && previous.status != AudioPermissionStatus.undetermined),
      );
    } else if (!next.canScan &&
        previous != null &&
        (previous.canScan || previous.status == AudioPermissionStatus.undetermined)) {
      _reconcileTimer?.cancel();
      if (previous.canScan) {
        unawaited(ref.read(libraryControllerProvider.notifier).cancel());
      }
      unawaited(
        ref.read(libraryRepositoryProvider).setSourceAvailability('media-store', 'revoked'),
      );
    }
    state = StartupState(
      permission: next,
      manualLibraryVisible: _manualLibraryVisible,
      hasPersistedTracks: state.hasPersistedTracks,
    );
  }

  void onLibraryChanged(LibraryState? previous, LibraryState next) {
    // Once persisted tracks are confirmed present, per-batch inserts during a
    // scan do not need to re-query hasTracks (which also rebuilt this notifier's
    // watched dependency on every progress tick).
    if ((next.progress?.insertedCount ?? 0) > 0 && !state.hasPersistedTracks) {
      ref.invalidate(hasTracksProvider);
    }
    if ((next.progress?.insertedCount ?? 0) > 0 &&
        !state.permission.canScan &&
        !_manualLibraryVisible) {
      _manualLibraryVisible = true;
      state = StartupState(
        permission: state.permission,
        manualLibraryVisible: _manualLibraryVisible,
        hasPersistedTracks: state.hasPersistedTracks,
      );
    }
  }

  void onLibraryChange(AsyncValue<String>? previous, AsyncValue<String> next) {
    if (!state.permission.canScan || next.value == null) return;
    _reconcileTimer?.cancel();
    _reconcileTimer = Timer(const Duration(milliseconds: 500), () {
      unawaited(ref.read(libraryControllerProvider.notifier).scanAll());
    });
  }
}
