import 'package:flutter/material.dart';
import 'package:minusic/l10n/app_localizations.dart';

/// Current application version, mirrored from pubspec.yaml (0.1.0+1).
const appVersion = '0.1.0+1';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 122 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Text(l10n.aboutTitle, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          Text(l10n.appName, style: Theme.of(context).textTheme.titleLarge),
          Text(l10n.appVersion(appVersion)),
          const SizedBox(height: 16),
          Text(l10n.privacyNote, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => showLicensePage(
              context: context,
              applicationName: l10n.appName,
              applicationVersion: appVersion,
            ),
            icon: const Icon(Icons.description_outlined),
            label: Text(l10n.thirdPartyLicenses),
          ),
        ],
      ),
    );
  }
}
