import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/features/onboarding/data/permission_repository.dart';
import 'package:minusic/features/onboarding/ui/permission_controller.dart';
import 'package:minusic/features/onboarding/ui/onboarding_page.dart';
import 'package:minusic/l10n/app_localizations.dart';

class PermissionGate extends ConsumerStatefulWidget {
  const PermissionGate({super.key});

  @override
  ConsumerState<PermissionGate> createState() => _PermissionGateState();
}

class _PermissionGateState extends ConsumerState<PermissionGate> with WidgetsBindingObserver {
  var _manualLibraryVisible = false;
  Timer? _reconcileTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(permissionControllerProvider.notifier).initialize();
    });
  }

  @override
  void dispose() {
    _reconcileTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshAfterResume();
  }

  Future<void> _refreshAfterResume() async {
    final wasGranted = ref.read(permissionControllerProvider).canScan;
    await ref.read(permissionControllerProvider.notifier).refreshFromSystem();
    if (wasGranted && ref.read(permissionControllerProvider).canScan) {
      await ref.read(libraryControllerProvider.notifier).scanAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final snapshot = ref.watch(permissionControllerProvider);
    final persistedTracks = snapshot.canScan ? false : ref.watch(hasTracksProvider).value ?? false;
    ref.listen<PermissionSnapshot>(permissionControllerProvider, (previous, next) {
      if (next.canScan && previous?.canScan != true) {
        ref.read(libraryControllerProvider.notifier).scanAll();
      } else if (!next.canScan &&
          previous != null &&
          (previous.canScan || previous.status == AudioPermissionStatus.undetermined)) {
        if (previous.canScan) {
          ref.read(libraryControllerProvider.notifier).cancel();
        }
        ref.read(libraryRepositoryProvider).setSourceAvailability('media-store', 'revoked');
      }
    });
    ref.listen<LibraryState>(libraryControllerProvider, (previous, next) {
      if ((next.progress?.insertedCount ?? 0) > 0 &&
          !ref.read(permissionControllerProvider).canScan &&
          mounted &&
          !_manualLibraryVisible) {
        setState(() => _manualLibraryVisible = true);
      }
    });
    if (snapshot.canScan) {
      ref.listen<AsyncValue<String>>(libraryChangesProvider, (previous, next) {
        if (next.value == null) return;
        _reconcileTimer?.cancel();
        _reconcileTimer = Timer(const Duration(milliseconds: 500), () {
          if (mounted) ref.read(libraryControllerProvider.notifier).scanAll();
        });
      });
    }

    if (snapshot.canScan || _manualLibraryVisible || persistedTracks) {
      return const LibraryPage();
    }
    if (snapshot.status == AudioPermissionStatus.undetermined) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.appName)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return const OnboardingPage();
  }
}
