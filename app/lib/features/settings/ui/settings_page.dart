// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';
import 'package:minusic/features/backup/ui/backup_providers.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/features/settings/data/app_version_repository.dart';
import 'package:minusic/features/settings/ui/about_page.dart' show appVersion;
import 'package:minusic/features/settings/ui/settings_labels.dart';
import 'package:minusic/features/settings/ui/settings_widgets.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/haptics.dart';

final _settingsVersionProvider = FutureProvider<String>((ref) async {
  final label = await ref.watch(appVersionRepositoryProvider).readVersionLabel();
  return label ?? appVersion;
});

/// 设置页（PAGE-SETTINGS，2026-12-29 定版）：个性化与语言（外观入口+
/// 语言三选）→ 播放（播放体验入口）→ 数据与备份 → 关于。
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  RestoreResult? _bannerResult;
  var _shownWhileCurrent = false;
  var _clearScheduled = false;
  var _aboutExpanded = false;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(lastRestoreResultProvider);
    if (initial != null) _adopt(initial);
    ref.listenManual<RestoreResult?>(lastRestoreResultProvider, (previous, next) {
      if (next != null && !identical(next, _bannerResult)) {
        setState(() => _adopt(next));
      }
    });
  }

  void _adopt(RestoreResult result) {
    _bannerResult = result;
    _shownWhileCurrent = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(lastRestoreResultProvider.notifier).consume(result);
    });
  }

  void _scheduleClearAfterLeaving() {
    if (_clearScheduled) return;
    _clearScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _clearScheduled = false;
      if (!mounted) return;
      final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
      if (!isCurrent && _shownWhileCurrent && _bannerResult != null) {
        setState(() {
          _bannerResult = null;
          _shownWhileCurrent = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    if (_bannerResult != null) {
      if (isCurrent) {
        _shownWhileCurrent = true;
      } else if (_shownWhileCurrent) {
        _scheduleClearAfterLeaving();
      }
    }
    final shownResult = isCurrent ? _bannerResult : null;
    final appSettings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final inset = MediaQuery.sizeOf(context).width < 375 ? 16.0 : 22.0;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          inset,
          8,
          inset,
          32 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          SettingsPageHeader(title: l10n.settingsTitle),
          if (shownResult != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: InlineFeedbackBanner(
                text: [
                  l10n.restoreSuccess,
                  if (shownResult.safetyBackupUri != null)
                    l10n.restoreSafetyNote(shownResult.safetyBackupUri!),
                  if (shownResult.pendingSourceNames.isNotEmpty)
                    '${l10n.restorePendingSources}: ${shownResult.pendingSourceNames.join('、')}',
                ].join('\n'),
                tone: shownResult.pendingSourceNames.isEmpty ? UndoTone.success : UndoTone.warning,
                onDismiss: () {
                  ref.read(lastRestoreResultProvider.notifier).clear();
                  setState(() {
                    _bannerResult = null;
                    _shownWhileCurrent = false;
                  });
                },
              ),
            ),
          SettingsGroupLabel(first: true, text: l10n.settingsPersonalizationGroup),
          SettingsGroup(
            children: [
              SettingsEntry(
                icon: MinusicIcons.sliders,
                title: l10n.appearanceTitle,
                note: appearanceNote(l10n, appSettings),
                trailingDotColor: Color(appSettings.accentColorValue),
                onTap: () => _push(context, '/settings/appearance'),
              ),
              const _LanguageSelector(),
            ],
          ),
          SettingsGroupLabel(text: l10n.settingsPlaybackGroup),
          SettingsGroup(
            children: [
              SettingsEntry(
                icon: MinusicIcons.disc,
                title: l10n.playbackTitle,
                note: appSettings.autoLyrics
                    ? l10n.settingsPlaybackNoteLyrics(transitionName(l10n, appSettings.transition))
                    : l10n.settingsPlaybackNote(transitionName(l10n, appSettings.transition)),
                onTap: () => _push(context, '/settings/playback'),
              ),
            ],
          ),
          SettingsGroupLabel(text: l10n.settingsDataGroup),
          SettingsGroup(
            children: [
              SettingsEntry(
                icon: MinusicIcons.music,
                title: l10n.sourcesTitle,
                note: l10n.manageMusicNote,
                onTap: () => _push(context, '/sources'),
              ),
              SettingsEntry(
                icon: MinusicIcons.history,
                title: l10n.recentTitle,
                note: l10n.clearHistory,
                onTap: () => _push(context, '/settings/history'),
              ),
              SettingsEntry(
                icon: MinusicIcons.download,
                title: l10n.backupRestoreTitle,
                note: l10n.backupRestoreNote,
                onTap: () => _push(context, '/settings/backup'),
              ),
            ],
          ),
          SettingsGroupLabel(text: l10n.settingsAboutGroup),
          SettingsGroup(
            children: [
              SettingsEntry(
                icon: MinusicIcons.info,
                title: l10n.aboutLicensesTitle,
                note: l10n.aboutNote,
                expanded: _aboutExpanded,
                onTap: () => setState(() => _aboutExpanded = !_aboutExpanded),
              ),
              if (_aboutExpanded) const _AboutDetails(),
            ],
          ),
        ],
      ),
    );
  }

  void _push(BuildContext context, String suffix) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final prefix = GoRouterState.of(context).uri.path.startsWith('/mine') ? '/mine' : '/library';
    router.push('$prefix$suffix');
  }
}

class _AboutDetails extends ConsumerWidget {
  const _AboutDetails();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final version = ref.watch(_settingsVersionProvider).value ?? appVersion;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${l10n.appName} · ${l10n.appVersion(version)}',
            style: TextStyle(color: colors.text, fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(l10n.privacyNote, style: TextStyle(color: colors.muted, fontSize: 12, height: 1.45)),
          const SizedBox(height: 12),
          UiButton(
            variant: UiButtonVariant.secondary,
            onPressed: () {
              AppHaptics.selectionClick();
              showLicensePage(
                context: context,
                applicationName: l10n.appName,
                applicationVersion: version,
              );
            },
            icon: MinusicIcons.file,
            label: l10n.thirdPartyLicenses,
          ),
        ],
      ),
    );
  }
}

/// 语言三选分段（跟随系统/中文/English，无繁体）；备注显示当前解析值。
class _LanguageSelector extends ConsumerWidget {
  const _LanguageSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = appColorsOf(context);
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final repository = ref.watch(appSettingsRepositoryProvider);
    final resolvedName = Localizations.localeOf(context).languageCode == 'en'
        ? 'English'
        : l10n.languageChinese;
    String nameOf(LanguageChoice choice) => switch (choice) {
      LanguageChoice.system => l10n.languageSystem,
      LanguageChoice.simplifiedChinese => l10n.languageChinese,
      LanguageChoice.english => 'English',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SettingsIcon(icon: MinusicIcons.globe),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.languageTitle,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      settings.language == LanguageChoice.system
                          ? l10n.languageCurrentSystem(resolvedName)
                          : l10n.languageCurrent(nameOf(settings.language)),
                      style: TextStyle(color: colors.muted, fontSize: 12, height: 1.45),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SettingsSegmented<LanguageChoice>(
            values: LanguageChoice.values,
            selected: settings.language,
            labelOf: nameOf,
            onChanged: repository.saveLanguage,
          ),
        ],
      ),
    );
  }
}
