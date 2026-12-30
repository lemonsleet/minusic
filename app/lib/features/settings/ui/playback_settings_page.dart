import 'dart:async';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/features/settings/ui/settings_labels.dart';
import 'package:minusic/features/settings/ui/settings_widgets.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/widgets/inline_feedback.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/scroll_behavior.dart';

/// 播放体验子页（PAGE-PLAYBACK）：通用三项（自动歌词开关 + 本机服务地址/
/// 令牌）→ 歌曲过渡五项 B 图标横排（全部可选中并持久化，非「关闭」展示
/// 交叠时长滑杆）→ 音效两项（播放淡入淡出、唱片底噪及强度滑杆）。
/// 开关关时滑杆不占高度；底层歌词获取/过渡引擎/底噪音频合成可延后接入，
/// 但 UI 与偏好持久化完整可用。
class PlaybackSettingsPage extends ConsumerStatefulWidget {
  const PlaybackSettingsPage({super.key});
  @override
  ConsumerState<PlaybackSettingsPage> createState() => _PlaybackSettingsPageState();
}

class _PlaybackSettingsPageState extends ConsumerState<PlaybackSettingsPage> {
  final _urlController = TextEditingController();
  final _tokenController = TextEditingController();
  late final ProviderSubscription<AsyncValue<AppSettings>> _settingsSub;
  var _urlDirty = false;
  var _tokenDirty = false;
  var _saveFailed = false;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(appSettingsProvider).value;
    if (initial != null) {
      _urlController.text = initial.lyricsServiceUrl;
      _tokenController.text = initial.lyricsToken;
    }
    // Sync external updates (initial DB load / restore) outside build() and
    // never clobber text the user is actively editing.
    _settingsSub = ref.listenManual<AsyncValue<AppSettings>>(appSettingsProvider, (previous, next) {
      final settings = next.value;
      if (settings == null || !mounted) return;
      if (!_urlDirty && _urlController.text != settings.lyricsServiceUrl) {
        _urlController.text = settings.lyricsServiceUrl;
      }
      if (!_tokenDirty && _tokenController.text != settings.lyricsToken) {
        _tokenController.text = settings.lyricsToken;
      }
    });
  }

  @override
  void dispose() {
    _settingsSub.close();
    _urlController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _persist(Future<void> Function() action) async {
    try {
      await action();
      if (mounted && _saveFailed) setState(() => _saveFailed = false);
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final repository = ref.watch(appSettingsRepositoryProvider);
    final inset = MediaQuery.sizeOf(context).width < 375 ? 16.0 : 18.0;
    String seconds(double v) =>
        l10n.secondsValue(v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1));
    String noiseLevel(int percent) => percent <= 33
        ? l10n.vinylNoiseWeak
        : percent <= 66
        ? l10n.vinylNoiseMedium
        : l10n.vinylNoiseRich;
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
          SettingsPageHeader(title: l10n.playbackTitle),
          if (_saveFailed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: InlineFeedbackBanner(
                text: l10n.settingsSaveFailed,
                tone: UndoTone.warning,
                onDismiss: () => setState(() => _saveFailed = false),
              ),
            ),
          SettingsGroupLabel(text: l10n.playbackGeneralGroup),
          SettingsGroup(
            children: [
              SettingsSwitchRow(
                icon: MinusicIcons.circlePlay,
                title: l10n.autoPlayTitle,
                note: l10n.autoPlayNote,
                value: settings.autoPlayOnLaunch,
                onChanged: (v) => _persist(() => repository.savePlayback(autoPlayOnLaunch: v)),
              ),
              SettingsSwitchRow(
                icon: MinusicIcons.skipForward,
                title: l10n.skipErrorsTitle,
                note: l10n.skipErrorsNote,
                value: settings.skipErrors,
                onChanged: (v) => _persist(() => repository.savePlayback(skipErrors: v)),
              ),
              SettingsSwitchRow(
                icon: MinusicIcons.lyrics,
                title: l10n.autoLyricsTitle,
                note: l10n.autoLyricsNote,
                value: settings.autoLyrics,
                onChanged: (v) => _persist(() => repository.savePlayback(autoLyrics: v)),
                expanded: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SettingsInputField(
                      label: l10n.lyricsServiceUrl,
                      controller: _urlController,
                      onChanged: (v) {
                        _urlDirty = true;
                        unawaited(_persist(() => repository.savePlayback(lyricsServiceUrl: v)));
                      },
                    ),
                    SettingsInputField(
                      label: l10n.lyricsToken,
                      hint: l10n.lyricsTokenHint,
                      controller: _tokenController,
                      obscureText: true,
                      onChanged: (v) {
                        _tokenDirty = true;
                        unawaited(_persist(() => repository.savePlayback(lyricsToken: v)));
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          SettingsGroupLabel(text: l10n.playbackTransitionGroup),
          SettingsGroup(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                child: _TransitionPicker(
                  settings: settings,
                  onSelect: (choice) => _persist(() => repository.savePlayback(transition: choice)),
                  slider: settings.transition == TransitionChoice.off
                      ? null
                      : SettingsSliderRow(
                          label: l10n.transitionMaxSecondsLabel,
                          value: settings.transitionSeconds,
                          min: 0.5,
                          max: 10,
                          divisions: 19,
                          valueLabel: seconds,
                          onSave: (v) =>
                              _persist(() => repository.savePlayback(transitionSeconds: v)),
                        ),
                ),
              ),
            ],
          ),
          SettingsGroupLabel(text: l10n.playbackSoundGroup),
          SettingsGroup(
            children: [
              SettingsSwitchRow(
                icon: MinusicIcons.waveform,
                title: l10n.playFadeTitle,
                note: l10n.playFadeNote,
                value: settings.crossfadeEnabled,
                onChanged: (v) => _persist(
                  () => repository.saveCrossfade(enabled: v, seconds: settings.crossfadeSeconds),
                ),
                expanded: SettingsSliderRow(
                  label: l10n.transitionSecondsLabel,
                  value: settings.crossfadeSeconds,
                  min: 0.5,
                  max: 5,
                  divisions: 9,
                  valueLabel: seconds,
                  onSave: (v) =>
                      _persist(() => repository.saveCrossfade(enabled: true, seconds: v)),
                ),
              ),
              SettingsSwitchRow(
                icon: MinusicIcons.disc,
                title: l10n.vinylNoiseTitle,
                note: l10n.vinylNoiseNote,
                value: settings.vinylNoiseEnabled,
                onChanged: (v) => _persist(() => repository.savePlayback(vinylNoiseEnabled: v)),
                expanded: SettingsSliderRow(
                  label: l10n.vinylNoiseTitle,
                  value: settings.vinylNoisePercent.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 20,
                  valueLabel: (v) => l10n.vinylNoiseValue(noiseLevel(v.round()), v.round()),
                  onSave: (v) =>
                      _persist(() => repository.savePlayback(vinylNoisePercent: v.round())),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TransitionPicker extends StatelessWidget {
  const _TransitionPicker({required this.settings, required this.onSelect, this.slider});
  final AppSettings settings;
  final ValueChanged<TransitionChoice> onSelect;
  final Widget? slider;

  static const Map<TransitionChoice, MinusicIconData> _icons = {
    TransitionChoice.rhythmFusion: MinusicIcons.activity,
    TransitionChoice.natural: MinusicIcons.wave,
    TransitionChoice.crossfade: MinusicIcons.swap,
    TransitionChoice.gapless: MinusicIcons.infinity,
    TransitionChoice.off: MinusicIcons.power,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = appColorsOf(context);
    final largeText = MediaQuery.textScalerOf(context).scale(12) >= 15.5;
    final note = switch (settings.transition) {
      TransitionChoice.rhythmFusion => l10n.transitionRhythmNote,
      TransitionChoice.natural => l10n.transitionNaturalNote,
      TransitionChoice.crossfade => l10n.transitionCrossfadeNote,
      TransitionChoice.gapless => l10n.transitionGaplessNote,
      TransitionChoice.off => l10n.transitionOffNote,
    };
    Widget card(TransitionChoice choice, {required bool largeText}) {
      final selected = settings.transition == choice;
      final iconColor = selected ? colors.accentFg : colors.muted;
      final icon = _icons[choice] ?? MinusicIcons.activity;
      return Semantics(
        button: true,
        selected: selected,
        label: transitionName(l10n, choice),
        child: Material(
          color: selected ? colors.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onSelect(choice),
            child: Container(
              constraints: BoxConstraints(minHeight: largeText ? 48 : 68),
              padding: EdgeInsets.symmetric(horizontal: largeText ? 12 : 4, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? colors.accentFg : colors.line,
                  width: selected ? 1.6 : 1,
                ),
              ),
              child: largeText
                  ? Row(
                      children: [
                        MinusicIcon(icon, color: iconColor, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            transitionName(l10n, choice),
                            maxLines: 2,
                            overflow: TextOverflow.visible,
                            style: TextStyle(
                              color: selected ? colors.accentFg : colors.text,
                              fontSize: 14,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MinusicIcon(icon, color: iconColor, size: 20),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: double.infinity,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: UnconstrainedBox(
                              child: Text(
                                transitionName(l10n, choice),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: selected ? colors.accentFg : colors.muted,
                                  fontSize: 12,
                                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (largeText || constraints.maxWidth < 240) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, choice) in TransitionChoice.values.indexed) ...[
                    if (index > 0) const SizedBox(height: 8),
                    card(choice, largeText: true),
                  ],
                ],
              );
            }
            return ScrollConfiguration(
              behavior: const AppClampingScrollBehavior(),
              child: SingleChildScrollView(
                key: const Key('transition-picker-scroll'),
                physics: const ClampingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (index, choice) in TransitionChoice.values.indexed) ...[
                      if (index > 0) const SizedBox(width: 8),
                      SizedBox(width: 96, child: card(choice, largeText: false)),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Text(
          note,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: colors.muted, fontSize: 13),
        ),
        ?slider,
      ],
    );
  }
}
