import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:minusic/l10n/app_localizations.dart';

/// Fallback mirroring pubspec.yaml (0.2.0+3) before PackageInfo resolves.
const appVersion = '0.2.0+3';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  static const _channel = MethodChannel('system_permissions');
  String _version = appVersion;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await _channel.invokeMapMethod<String, Object?>('getAppVersion');
      final name = info?['versionName'] as String?;
      final code = info?['versionCode'] as int?;
      if (name != null && name.isNotEmpty && code != null && mounted) {
        setState(() => _version = '$name+$code');
      }
    } on PlatformException {
      // Keep fallback version when platform info is unavailable.
    } on MissingPluginException {
      // Widget tests without a mock handler keep the fallback version.
    }
  }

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
          Text(l10n.appVersion(_version)),
          const SizedBox(height: 16),
          Text(l10n.privacyNote, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => showLicensePage(
              context: context,
              applicationName: l10n.appName,
              applicationVersion: _version,
            ),
            icon: const Icon(Icons.description_outlined),
            label: Text(l10n.thirdPartyLicenses),
          ),
        ],
      ),
    );
  }
}
