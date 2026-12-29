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

/// 播放体验子页（PAGE-PLAYBACK，2026-12-29 新增）：通用三项 → 歌曲过渡
/// 五项 B 图标横排 → 音效两项。开关关时滑杆不占高度。节奏融合需原生
/// DSP、唱片底噪噪声源未决：选项保留并标注暂未生效，不假装实现。
class PlaybackSettingsPage extends ConsumerStatefulWidget {
  const PlaybackSettingsPage({super.key});
  @override
  ConsumerState<PlaybackSettingsPage> createState() => _PlaybackSettingsPageState();
}

class _PlaybackSettingsPageState extends ConsumerState<PlaybackSettingsPage> {
  var _saveFailed = false;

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
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          inset,
          8,
          inset,
          122 + MediaQuery.viewPaddingOf(context).bottom,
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
                icon: Icons.play_circle_outline,
                title: l10n.autoPlayTitle,
                note: l10n.autoPlayNote,
                value: settings.autoPlayOnLaunch,
                onChanged: (v) => _persist(() => repository.savePlayback(autoPlayOnLaunch: v)),
              ),
              SettingsSwitchRow(
                icon: Icons.skip_next_outlined,
                title: l10n.skipErrorsTitle,
                note: l10n.skipErrorsNote,
                value: settings.skipErrors,
                onChanged: (v) => _persist(() => repository.savePlayback(skipErrors: v)),
              ),
              SettingsSwitchRow(
                icon: Icons.lyrics_outlined,
                title: l10n.autoLyricsTitle,
                note: l10n.autoLyricsNote,
                value: settings.autoLyrics,
                onChanged: (v) => _persist(() => repository.savePlayback(autoLyrics: v)),
                expanded: _LyricsFields(settings: settings),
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
                  slider:
                      (settings.transition == TransitionChoice.crossfade ||
                          settings.transition == TransitionChoice.natural)
                      ? SettingsSliderRow(
                          label: settings.transition == TransitionChoice.natural
                              ? l10n.transitionMaxSecondsLabel
                              : l10n.transitionSecondsLabel,
                          value: settings.transitionSeconds,
                          min: 0.5,
                          max: 10,
                          divisions: 19,
                          valueLabel: seconds,
                          onSave: (v) =>
                              _persist(() => repository.savePlayback(transitionSeconds: v)),
                        )
                      : null,
                ),
              ),
            ],
          ),
          SettingsGroupLabel(text: l10n.playbackSoundGroup),
          SettingsGroup(
            children: [
              SettingsSwitchRow(
                icon: Icons.graphic_eq_outlined,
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
                icon: Icons.album_outlined,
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
                  valueLabel: (v) => l10n.vinylNoiseValue(
                    v <= 33
                        ? l10n.vinylNoiseWeak
                        : v <= 66
                        ? l10n.vinylNoiseMedium
                        : l10n.vinylNoiseRich,
                    v.round(),
                  ),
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

class _LyricsFields extends ConsumerStatefulWidget {
  const _LyricsFields({required this.settings});
  final AppSettings settings;
  @override
  ConsumerState<_LyricsFields> createState() => _LyricsFieldsState();
}

class _LyricsFieldsState extends ConsumerState<_LyricsFields> {
  late final _url = TextEditingController(text: widget.settings.lyricsServiceUrl);
  late final _token = TextEditingController(text: widget.settings.lyricsToken);

  @override
  void dispose() {
    _url.dispose();
    _token.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = appColorsOf(context);
    final repository = ref.watch(appSettingsRepositoryProvider);
    InputDecoration decoration(String label, {String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      isDense: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(50, 8, 0, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _url,
            decoration: decoration(l10n.lyricsServiceUrl),
            keyboardType: TextInputType.url,
            autocorrect: false,
            onSubmitted: (v) => repository.savePlayback(lyricsServiceUrl: v),
            onTapOutside: (_) => repository.savePlayback(lyricsServiceUrl: _url.text),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _token,
            decoration: decoration(l10n.lyricsToken),
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (v) => repository.savePlayback(lyricsToken: v),
            onTapOutside: (_) => repository.savePlayback(lyricsToken: _token.text),
          ),
          const SizedBox(height: 6),
          Text(l10n.lyricsTokenHint, style: TextStyle(color: colors.muted, fontSize: 12)),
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

  static const _icons = {
    TransitionChoice.rhythmFusion: Icons.multiline_chart,
    TransitionChoice.natural: Icons.waves_outlined,
    TransitionChoice.crossfade: Icons.swap_horiz,
    TransitionChoice.gapless: Icons.link,
    TransitionChoice.off: Icons.power_settings_new,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = appColorsOf(context);
    final note = switch (settings.transition) {
      TransitionChoice.rhythmFusion => l10n.transitionRhythmNote,
      TransitionChoice.natural => l10n.transitionNaturalNote,
      TransitionChoice.crossfade => l10n.transitionCrossfadeNote,
      TransitionChoice.gapless => l10n.transitionGaplessNote,
      TransitionChoice.off => l10n.transitionOffNote,
    };
    Widget card(TransitionChoice choice) {
      final selected = settings.transition == choice;
      final pending = choice == TransitionChoice.rhythmFusion;
      return Semantics(
        button: true,
        selected: selected,
        label: pending
            ? '${transitionName(l10n, choice)} · ${l10n.transitionPendingBadge}'
            : transitionName(l10n, choice),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Opacity(
              opacity: pending ? 0.55 : 1,
              child: Material(
                color: selected ? colors.accentSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onSelect(choice),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 64),
                    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? colors.accentFg : colors.line,
                        width: selected ? 1.6 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _icons[choice],
                          color: selected ? colors.accentFg : colors.muted,
                          size: 22,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          transitionName(l10n, choice),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selected ? colors.accentFg : colors.muted,
                            fontSize: 12.5,
                            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (pending)
              Positioned(
                top: -6,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: colors.muted,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    l10n.transitionPendingBadge,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final wrap =
                constraints.maxWidth < 300 || MediaQuery.textScalerOf(context).scale(1) > 1.3;
            if (wrap) {
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final choice in TransitionChoice.values)
                    SizedBox(width: (constraints.maxWidth - 16) / 3, child: card(choice)),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (index, choice) in TransitionChoice.values.indexed) ...[
                  if (index > 0) const SizedBox(width: 8),
                  Expanded(child: card(choice)),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        Text(
          note,
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.muted, fontSize: 13),
        ),
        ?slider,
      ],
    );
  }
}
