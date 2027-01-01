import 'dart:convert';

// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/controls.dart';
import 'package:minusic/ui/haptics.dart';

enum RippleParam {
  edge(.25, 0, .6),
  refraction(1, 0, 3),
  speed(1, .1, 3),
  rhythm(1, 0, 1),
  scale(1, .6, 1.15),
  glow(1, 0, 4),
  density(1, 0, 3),
  brightness(1, 0, 5),
  streak(1, 0, 3),
  idle(.32, 0, 1);

  const RippleParam(this.initial, this.min, this.max);
  final double initial;
  final double min;
  final double max;

  String label(AppLocalizations l) => switch (this) {
    edge => l.rippleEdge,
    refraction => l.rippleRefraction,
    speed => l.rippleSpeed,
    rhythm => l.rippleRhythm,
    scale => l.rippleScale,
    glow => l.rippleGlow,
    density => l.rippleDensity,
    brightness => l.rippleBrightness,
    streak => l.rippleStreak,
    idle => l.rippleIdle,
  };

  String format(double value) =>
      this == edge || this == rhythm ? '${(value * 100).round()}%' : '${value.toStringAsFixed(2)}×';
}

typedef RippleValues = Map<RippleParam, double>;
final rippleSettingsProvider = AsyncNotifierProvider<RippleSettings, RippleValues>(
  RippleSettings.new,
);

class RippleSettings extends AsyncNotifier<RippleValues> {
  static const storageKey = 'player.waterRipple.v1';

  @override
  Future<RippleValues> build() async {
    final raw = await ref.watch(appDatabaseProvider).readSetting(storageKey);
    if (raw == null) return {};
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return {};
      return {
        for (final p in RippleParam.values)
          if (json[p.name] case final num n when n.isFinite) p: n.toDouble().clamp(p.min, p.max),
      };
    } on FormatException {
      return {};
    }
  }

  void preview(RippleParam p, double value) {
    state = AsyncData({...?state.value, p: value});
  }

  Future<void> save(RippleValues values) async {
    state = AsyncData(values);
    try {
      await ref
          .read(appDatabaseProvider)
          .saveSetting(
            storageKey,
            jsonEncode({for (final e in values.entries) e.key.name: e.value}),
          );
    } catch (error, stack) {
      if (ref.mounted && identical(state.value, values)) state = AsyncError(error, stack);
    }
  }
}

class RippleSettingsSheet extends ConsumerWidget {
  const RippleSettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final settings = ref.watch(rippleSettingsProvider);
    final controller = ref.read(rippleSettingsProvider.notifier);
    final colors = Theme.of(context).extension<AppColors>()!;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .42,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l.rippleSettings,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(color: colors.text),
                    ),
                  ),
                  UiButton(
                    label: l.rippleReset,
                    variant: UiButtonVariant.text,
                    onPressed: settings.isLoading
                        ? null
                        : () {
                            AppHaptics.lightImpact();
                            controller.save({});
                          },
                  ),
                  UiButton(
                    label: l.doneAction,
                    variant: UiButtonVariant.text,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            if (settings.hasError)
              UiButton(
                label: l.rippleError,
                onPressed: () => ref.invalidate(rippleSettingsProvider),
              ),
            if (settings.value case final values?)
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  itemCount: RippleParam.values.length,
                  itemBuilder: (context, index) {
                    final p = RippleParam.values[index];
                    final value = values[p] ?? p.initial;
                    return Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            p.label(l),
                            style: TextStyle(fontSize: 14, color: colors.text),
                          ),
                        ),
                        Expanded(
                          flex: 5,
                          child: UiSlider(
                            key: ValueKey('ripple-${p.name}'),
                            semanticLabel: p.label(l),
                            value: value,
                            min: p.min,
                            max: p.max,
                            step: p.max <= 1 ? .01 : .05,
                            onPreview: (v) => controller.preview(p, v),
                            onChanged: (v) => controller.save({...values, p: v}),
                          ),
                        ),
                        SizedBox(
                          width: 62,
                          child: Text(
                            p.format(value),
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 14,
                              color: colors.accentFg,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
