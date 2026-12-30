// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/ui/icons.dart';

/// Shown instead of the library when the on-disk database was written by a
/// newer app version. The database is not opened, migrated or deleted;
/// reinstalling the newer build restores access with data intact.
class DatabaseDowngradeApp extends StatelessWidget {
  const DatabaseDowngradeApp({super.key, required this.error, this.localeOverride});

  final DatabaseDowngradeException error;
  final Locale? localeOverride;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'minusic',
      locale: localeOverride,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: (deviceLocale, supported) {
        switch (deviceLocale?.languageCode) {
          case 'zh':
            return const Locale('zh');
          case 'en':
            return const Locale('en');
          default:
            return const Locale('en');
        }
      },
      home: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context)!;
          return Scaffold(
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const MinusicIcon(MinusicIcons.download, size: 40),
                      const SizedBox(height: 16),
                      Text(
                        l10n.databaseDowngradeTitle,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.databaseDowngradeBody(error.databaseVersion, error.appVersion),
                        style: const TextStyle(fontSize: 15, height: 1.6),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
