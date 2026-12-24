import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/l10n/app_localizations.dart';

/// P0 settings: only 外观 → 本地备份与恢复 → 关于. No source-scan, 30s filter,
/// background, reduced-motion or dark-mode entries (approved density spec).
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(8, 8, 8, 122 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Row(
            children: [
              BackButton(onPressed: () => Navigator.maybePop(context)),
              Expanded(
                child: Text(
                  l10n.settingsTitle,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Entry(
            icon: Icons.palette_outlined,
            title: l10n.appearanceTitle,
            note: l10n.appearanceNote,
          ),
          _Entry(
            icon: Icons.backup_outlined,
            title: l10n.backupRestoreTitle,
            note: l10n.backupRestoreNote,
            onTap: () {
              final prefix = GoRouterState.of(context).uri.path.startsWith('/mine')
                  ? '/mine'
                  : '/library';
              context.push('$prefix/settings/backup');
            },
          ),
          _Entry(
            icon: Icons.info_outline,
            title: l10n.aboutTitle,
            note: l10n.aboutNote,
            onTap: () {
              final prefix = GoRouterState.of(context).uri.path.startsWith('/mine')
                  ? '/mine'
                  : '/library';
              context.push('$prefix/settings/about');
            },
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(l10n.privacyNote, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.icon, required this.title, required this.note, this.onTap});

  final IconData icon;
  final String title;
  final String note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: title,
      container: true,
      child: ListTile(
        minVerticalPadding: 20,
        leading: Icon(icon, size: 30),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(note, maxLines: 3),
        trailing: onTap == null ? null : const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
