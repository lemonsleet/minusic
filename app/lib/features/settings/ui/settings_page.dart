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
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';

final _settingsVersionProvider = FutureProvider<String>((ref) async {
  final label = await ref.watch(appVersionRepositoryProvider).readVersionLabel();
  return label ?? appVersion;
});

/// 设置页（docs/design v1.11.0 PAGE-SETTINGS）：分组卡片布局。
///
/// 外观、多语言与歌曲淡入淡出均为真实设置，持久化在 settings_entries 并随
/// 本地备份导出/恢复。核心顺序保持外观 → 本地备份与恢复 → 关于。
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  RestoreResult? _bannerResult;
  RestoreResult? _notifiedResult;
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
    final colors = Theme.of(context).extension<AppColors>()!;
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    if (_bannerResult != null) {
      if (isCurrent) {
        _shownWhileCurrent = true;
      } else if (_shownWhileCurrent) {
        _scheduleClearAfterLeaving();
      }
    }
    final shownResult = isCurrent ? _bannerResult : null;
    if (shownResult != null && !identical(_notifiedResult, shownResult)) {
      _notifiedResult = shownResult;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final fullText = [
          l10n.restoreSuccess,
          if (shownResult.safetyBackupUri != null)
            l10n.restoreSafetyNote(shownResult.safetyBackupUri!),
        ].join('\n');
        if (shownResult.pendingSourceNames.isEmpty) {
          ref.read(messageToastProvider.notifier).show(fullText);
        } else {
          ref
              .read(importantAlertProvider.notifier)
              .show(
                ImportantAlertData(
                  dedupKey: 'restore-pending-sources',
                  title: l10n.restoreSuccess,
                  message: [
                    if (shownResult.safetyBackupUri != null)
                      l10n.restoreSafetyNote(shownResult.safetyBackupUri!),
                    '${l10n.restorePendingSources}: ${shownResult.pendingSourceNames.join('、')}',
                  ].join('\n'),
                  actionLabel: l10n.trackViewSources,
                  onAction: () {
                    final path = GoRouterState.of(context).uri.path;
                    final prefix = path.startsWith('/mine') ? '/mine' : '/library';
                    context.push('$prefix/sources');
                  },
                ),
              );
        }
      });
    } else if (shownResult == null) {
      if (_notifiedResult != null) {
        ref.read(messageToastProvider.notifier).clear();
      }
      _notifiedResult = null;
    }
    final appSettings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final inset = MediaQuery.sizeOf(context).width < 375 ? 16.0 : 18.0;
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
          Row(
            children: [
              BackButton(onPressed: () => Navigator.maybePop(context)),
              Expanded(
                child: Text(
                  l10n.settingsTitle,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.text, fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          _GroupLabel(text: l10n.settingsPersonalizationGroup),
          _SettingsGroup(
            children: [
              _Entry(
                icon: Icons.tune_outlined,
                title: l10n.appearanceTitle,
                note:
                    '${themeModeName(l10n, appSettings.themeMode)} · '
                    '${materialName(l10n, appSettings.material)} · '
                    '${accentName(l10n, appSettings.accent)}',
                onTap: () => _push(context, '/settings/appearance'),
              ),
              const _LanguageSelector(),
            ],
          ),
          _GroupLabel(text: l10n.settingsPlaybackGroup),
          const _SettingsGroup(children: [_CrossfadeControl()]),
          _GroupLabel(text: l10n.settingsDataGroup),
          _SettingsGroup(
            children: [
              _Entry(
                icon: Icons.download_outlined,
                title: l10n.backupRestoreTitle,
                note: l10n.backupRestoreNote,
                onTap: () => _push(context, '/settings/backup'),
              ),
            ],
          ),
          _GroupLabel(text: l10n.settingsAboutGroup),
          _SettingsGroup(
            children: [
              _Entry(
                icon: Icons.info_outline,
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
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => showLicensePage(
              context: context,
              applicationName: l10n.appName,
              applicationVersion: version,
            ),
            icon: const Icon(Icons.description_outlined, size: 18),
            label: Text(l10n.thirdPartyLicenses),
          ),
        ],
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Text(
        text,
        style: TextStyle(color: colors.muted, fontSize: 14, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return AppSurfaceCard(
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 66, color: colors.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({
    required this.icon,
    required this.title,
    required this.note,
    this.onTap,
    this.expanded,
  });

  final IconData icon;
  final String title;
  final String note;
  final VoidCallback? onTap;
  final bool? expanded;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: colors.accentFg, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: TextStyle(color: colors.text, fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 3),
                  Text(note, style: TextStyle(color: colors.muted, fontSize: 13, height: 1.35)),
                ],
              ),
            ),
            if (expanded != null)
              Icon(expanded! ? Icons.expand_less : Icons.expand_more, color: colors.muted, size: 22)
            else if (onTap != null)
              Icon(Icons.chevron_right, color: colors.muted, size: 20),
          ],
        ),
      ),
    );
    return Semantics(
      label: title,
      button: onTap != null,
      container: true,
      expanded: expanded,
      child: onTap == null
          ? row
          : Material(
              color: Colors.transparent,
              child: InkWell(onTap: onTap, child: row),
            ),
    );
  }
}

String _languageName(AppLocalizations l10n, LanguageChoice choice) => switch (choice) {
  LanguageChoice.system => l10n.languageSystem,
  LanguageChoice.simplifiedChinese => '简体中文',
  LanguageChoice.english => 'English',
  LanguageChoice.traditionalChinese => '繁體中文',
};

/// 多语言四选 2×2 网格（大字体单列），选中带勾选与描边。
class _LanguageSelector extends ConsumerWidget {
  const _LanguageSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final repository = ref.watch(appSettingsRepositoryProvider);
    final locale = Localizations.localeOf(context);
    final resolved = locale.languageCode == 'en'
        ? LanguageChoice.english
        : (locale.scriptCode == 'Hant' || const {'TW', 'HK', 'MO'}.contains(locale.countryCode))
        ? LanguageChoice.traditionalChinese
        : LanguageChoice.simplifiedChinese;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.language_outlined, color: colors.accentFg, size: 20),
              ),
              const SizedBox(width: 14),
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
                      l10n.languageCurrent(_languageName(l10n, resolved)),
                      style: TextStyle(color: colors.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final singleColumn =
                  constraints.maxWidth < 320 || MediaQuery.textScalerOf(context).scale(1) > 1.3;
              final choices = LanguageChoice.values;
              Widget cell(LanguageChoice choice) {
                final selected = settings.language == choice;
                return Semantics(
                  button: true,
                  selected: selected,
                  label: _languageName(l10n, choice),
                  child: Material(
                    color: selected ? colors.accentSoft : colors.surface,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => repository.saveLanguage(choice),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? colors.accentFg : colors.line,
                            width: selected ? 1.6 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _languageName(l10n, choice),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colors.text,
                                  fontSize: 15,
                                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                ),
                              ),
                            ),
                            if (selected) Icon(Icons.check, color: colors.accentFg, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }

              if (singleColumn) {
                return Column(
                  children: [
                    for (final choice in choices) ...[cell(choice), const SizedBox(height: 8)],
                  ],
                );
              }
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: cell(choices[0])),
                      const SizedBox(width: 8),
                      Expanded(child: cell(choices[1])),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: cell(choices[2])),
                      const SizedBox(width: 8),
                      Expanded(child: cell(choices[3])),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// 歌曲淡入淡出开关 + 0.5–5.0 秒滑杆与加减按钮，关闭时整组禁用半透明。
/// 滑杆本地乐观更新并在拖动结束时一次落库，避免每帧写库引起回跳。
class _CrossfadeControl extends ConsumerStatefulWidget {
  const _CrossfadeControl();

  @override
  ConsumerState<_CrossfadeControl> createState() => _CrossfadeControlState();
}

class _CrossfadeControlState extends ConsumerState<_CrossfadeControl> {
  double? _localSeconds;
  String? _error;

  Future<void> _save({bool? nextEnabled, double? nextSeconds}) async {
    final settings = ref.read(appSettingsProvider).value ?? const AppSettings();
    final enabled = nextEnabled ?? settings.crossfadeEnabled;
    final seconds = (nextSeconds ?? (_localSeconds ?? settings.crossfadeSeconds)).clamp(0.5, 5.0);
    setState(() {
      if (nextSeconds != null) _localSeconds = seconds.toDouble();
      _error = null;
    });
    try {
      await ref
          .read(appSettingsRepositoryProvider)
          .saveCrossfade(enabled: enabled, seconds: seconds.toDouble());
      if (mounted) setState(() => _localSeconds = null);
    } catch (_) {
      if (mounted) {
        setState(() {
          _localSeconds = null;
          _error = AppLocalizations.of(context)!.settingsSaveFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final enabled = settings.crossfadeEnabled;
    final seconds = _localSeconds ?? settings.crossfadeSeconds;
    final largeText = MediaQuery.textScalerOf(context).scale(15) > 22;
    final secondsLabel = seconds == seconds.roundToDouble()
        ? seconds.round().toString()
        : seconds.toStringAsFixed(1);
    final secondsText = Text(
      l10n.crossfadeSeconds(secondsLabel),
      style: TextStyle(color: colors.accentFg, fontSize: 15, fontWeight: FontWeight.w700),
    );

    final sliderRow = Row(
      children: [
        IconButton(
          tooltip: l10n.crossfadeDecrease,
          icon: const Icon(Icons.remove),
          onPressed: enabled && seconds > 0.5 ? () => _save(nextSeconds: seconds - 0.5) : null,
        ),
        Expanded(
          child: Slider(
            value: seconds,
            min: 0.5,
            max: 5,
            divisions: 9,
            label: l10n.crossfadeSeconds(secondsLabel),
            onChanged: enabled
                ? (value) => setState(() {
                    _localSeconds = value;
                  })
                : null,
            onChangeEnd: enabled ? (value) => _save(nextSeconds: value) : null,
          ),
        ),
        IconButton(
          tooltip: l10n.crossfadeIncrease,
          icon: const Icon(Icons.add),
          onPressed: enabled && seconds < 5 ? () => _save(nextSeconds: seconds + 0.5) : null,
        ),
        if (!largeText) ...[const SizedBox(width: 4), secondsText],
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.graphic_eq_outlined, color: colors.accentFg, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.crossfadeTitle,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(l10n.crossfadeNote, style: TextStyle(color: colors.muted, fontSize: 12)),
                  ],
                ),
              ),
              Semantics(
                label: l10n.crossfadeTitle,
                child: Switch(
                  value: enabled,
                  onChanged: (value) => _save(nextEnabled: value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Opacity(
            opacity: enabled ? 1 : 0.45,
            child: largeText
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [sliderRow, const SizedBox(height: 4), secondsText],
                  )
                : sliderRow,
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(_error!, style: const TextStyle(color: Color(0xFFB4483C), fontSize: 12)),
            ),
          ],
        ],
      ),
    );
  }
}
