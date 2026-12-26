// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/backup/domain/backup_models.dart';
import 'package:minusic/features/backup/ui/backup_providers.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/features/settings/ui/appearance_page.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';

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
  var _shownWhileCurrent = false;
  var _clearScheduled = false;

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

  /// Takes ownership of a fresh restore result: this page instance shows it
  /// once on top of the stack, and the global holder is cleared so no later
  /// Settings visit can ever resurrect it (review N2).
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
    final appSettings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, 8, 18, 32 + MediaQuery.viewPaddingOf(context).bottom),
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
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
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
                title: l10n.aboutTitle,
                note: l10n.aboutNote,
                onTap: () => _push(context, '/settings/about'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l10n.privacyNote,
              style: TextStyle(color: colors.muted, fontSize: 13, height: 1.45),
            ),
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
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 74, color: colors.line),
            children[i],
          ],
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
    final colors = Theme.of(context).extension<AppColors>()!;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: colors.accent, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  note,
                  maxLines: 3,
                  style: TextStyle(color: colors.muted, fontSize: 13, height: 1.35),
                ),
              ],
            ),
          ),
          if (onTap != null) Icon(Icons.chevron_right, color: colors.muted, size: 20),
        ],
      ),
    );
    return Semantics(
      label: title,
      button: onTap != null,
      container: true,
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
    final locale = Localizations.localeOf(context);
    final resolved = locale.languageCode == 'en'
        ? LanguageChoice.english
        : locale.scriptCode == 'Hant'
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
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.language_outlined, color: colors.accent, size: 24),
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
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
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
                    color: selected ? colors.accent.withValues(alpha: 0.10) : colors.surface,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () =>
                          ref.read(appSettingsRepositoryProvider).saveLanguage(choice),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? colors.accent : colors.line,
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
                            if (selected) Icon(Icons.check, color: colors.accent, size: 20),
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
class _CrossfadeControl extends ConsumerWidget {
  const _CrossfadeControl();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final enabled = settings.crossfadeEnabled;
    final seconds = settings.crossfadeSeconds;
    final secondsLabel = seconds == seconds.roundToDouble()
        ? seconds.round().toString()
        : seconds.toStringAsFixed(1);

    void save({bool? nextEnabled, double? nextSeconds}) {
      ref
          .read(appSettingsRepositoryProvider)
          .saveCrossfade(
            enabled: nextEnabled ?? enabled,
            seconds: (nextSeconds ?? seconds).clamp(0.5, 5.0),
          );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.graphic_eq_outlined, color: colors.accent, size: 24),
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
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.crossfadeNote,
                      style: TextStyle(color: colors.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Semantics(
                label: l10n.crossfadeTitle,
                child: Switch(
                  value: enabled,
                  onChanged: (value) => save(nextEnabled: value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Opacity(
            opacity: enabled ? 1 : 0.45,
            child: Row(
              children: [
                IconButton(
                  tooltip: l10n.crossfadeDecrease,
                  icon: const Icon(Icons.remove),
                  onPressed: enabled && seconds > 0.5
                      ? () => save(nextSeconds: seconds - 0.5)
                      : null,
                ),
                Expanded(
                  child: Slider(
                    value: seconds,
                    min: 0.5,
                    max: 5,
                    divisions: 9,
                    label: l10n.crossfadeSeconds(secondsLabel),
                    onChanged: enabled ? (value) => save(nextSeconds: value) : null,
                  ),
                ),
                IconButton(
                  tooltip: l10n.crossfadeIncrease,
                  icon: const Icon(Icons.add),
                  onPressed: enabled && seconds < 5
                      ? () => save(nextSeconds: seconds + 0.5)
                      : null,
                ),
                SizedBox(
                  width: 56,
                  child: Text(
                    l10n.crossfadeSeconds(secondsLabel),
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: colors.accent,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
