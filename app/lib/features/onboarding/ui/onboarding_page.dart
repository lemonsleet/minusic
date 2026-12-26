// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/onboarding/data/permission_repository.dart';
import 'package:minusic/features/onboarding/ui/permission_controller.dart';
import 'package:minusic/l10n/app_localizations.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  var _deferred = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final snapshot = ref.watch(permissionControllerProvider);
    final library = ref.watch(libraryControllerProvider);
    final permanent = snapshot.status == AudioPermissionStatus.deniedPermanent;
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 12, 24, 122 + MediaQuery.viewPaddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.appName, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 24),
            Text(l10n.permissionTitle, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text(l10n.permissionExplanation),
            if (_deferred)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Semantics(liveRegion: true, child: Text(l10n.permissionDeferred)),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: snapshot.isResolving
                  ? null
                  : () => permanent
                        ? ref.read(permissionControllerProvider.notifier).openSettings()
                        : ref.read(permissionControllerProvider.notifier).requestAgain(),
              child: Text(permanent ? l10n.openSystemSettings : l10n.allowAudio),
            ),
            TextButton(onPressed: () => setState(() => _deferred = true), child: Text(l10n.later)),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => ref.read(libraryControllerProvider.notifier).importFiles(),
              child: Text(l10n.manualPickFiles),
            ),
            OutlinedButton(
              onPressed: () => ref.read(libraryControllerProvider.notifier).importDirectory(),
              child: Text(l10n.manualPickDirectory),
            ),
            if (library.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Semantics(liveRegion: true, child: Text(l10n.scanFailed)),
              ),
          ],
        ),
      ),
    );
  }
}
