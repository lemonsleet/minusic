// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/settings/data/app_version_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/ui/icons.dart';

/// Fallback mirroring pubspec.yaml (0.2.0+4) before PackageInfo resolves.
const appVersion = '0.2.0+4';

final _aboutVersionProvider = FutureProvider<String>((ref) async {
  final label = await ref.watch(appVersionRepositoryProvider).readVersionLabel();
  return label ?? appVersion;
});

class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final version = ref.watch(_aboutVersionProvider).value ?? appVersion;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 32 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Text(l10n.aboutTitle, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          Text(l10n.appName, style: Theme.of(context).textTheme.titleLarge),
          Text(l10n.appVersion(version)),
          const SizedBox(height: 16),
          Text(l10n.privacyNote, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => showLicensePage(
              context: context,
              applicationName: l10n.appName,
              applicationVersion: version,
            ),
            icon: const MinusicIcon(MinusicIcons.file, size: 18),
            label: Text(l10n.thirdPartyLicenses),
          ),
        ],
      ),
    );
  }
}
