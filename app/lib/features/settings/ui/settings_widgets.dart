// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';

import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/controls.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/springs.dart';
import 'package:minusic/ui/tokens.dart';

/// Public keys for [SettingsSegmented] tests and layout assertions.
const Key settingsSegmentedKey = Key('settings-segmented');
const Key settingsSegmentedPillKey = Key('settings-segmented-pill');

/// Shared settings surfaces (2026-12-29 定版): group label with wide
/// letter-spacing, ~27dp group card, tinted circle icon (accent 11%),
/// segmented capsule, switch rows whose slider takes no height when off.

class SettingsGroupLabel extends StatelessWidget {
  const SettingsGroupLabel({super.key, required this.text, this.first = false});
  final bool first;
  final String text;
  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(0, first ? 4 : 18, 0, 8),
      child: Text(
        text,
        style: TextStyle(
          color: colors.muted,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.68,
        ),
      ),
    );
  }
}

class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    return AppSurfaceCard(
      radius: 27,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              ColoredBox(
                color: colors.line,
                child: const SizedBox(height: 1, width: double.infinity),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class SettingsIcon extends StatelessWidget {
  const SettingsIcon({super.key, required this.icon});
  final MinusicIconData icon;
  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.11),
        shape: BoxShape.circle,
      ),
      child: MinusicIcon(icon, color: colors.accentFg, size: 20),
    );
  }
}

class SettingsEntry extends StatelessWidget {
  const SettingsEntry({
    super.key,
    required this.icon,
    required this.title,
    required this.note,
    this.onTap,
    this.expanded,
    this.trailingDotColor,
  });
  final MinusicIconData icon;
  final String title;
  final String note;
  final VoidCallback? onTap;
  final bool? expanded;
  final Color? trailingDotColor;
  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          children: [
            SettingsIcon(icon: icon),
            const SizedBox(width: 12),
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
                  Text(note, style: TextStyle(color: colors.muted, fontSize: 12, height: 1.45)),
                ],
              ),
            ),
            if (trailingDotColor != null) ...[
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(color: trailingDotColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
            ],
            if (expanded != null)
              MinusicIcon(
                expanded! ? MinusicIcons.chevronUp : MinusicIcons.chevronDown,
                color: colors.muted,
                size: 20,
              )
            else if (onTap != null)
              MinusicIcon(MinusicIcons.forward, color: colors.muted, size: 18),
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

/// 40dp sliding-pill segmented control: a single accent pill slides under
/// transparent segment labels. Falls back to a vertical stack of ≥36dp rows
/// at large text (~1.5x) or narrow width (<280dp) so labels never clip.
class SettingsSegmented<T> extends StatelessWidget {
  const SettingsSegmented({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    this.containerKey,
  });
  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;
  final Key? containerKey;

  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final decoration = BoxDecoration(
      color: colors.line.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(13),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(13) >= 19.5;
        if (largeText || constraints.maxWidth < 280) {
          return Container(
            key: containerKey ?? settingsSegmentedKey,
            padding: const EdgeInsets.all(3),
            decoration: decoration,
            child: Column(
              children: [
                for (final (index, value) in values.indexed) ...[
                  if (index > 0) const SizedBox(height: 4),
                  _verticalSegment(context, value),
                ],
              ],
            ),
          );
        }

        final n = values.length;
        final rawIndex = values.indexOf(selected);
        final selectedIndex = rawIndex < 0 ? 0 : rawIndex.clamp(0, n > 0 ? n - 1 : 0);
        final pillAlignment = Alignment(n > 1 ? -1.0 + 2.0 * selectedIndex / (n - 1) : 0.0, 0);

        return Container(
          key: containerKey ?? settingsSegmentedKey,
          height: UiTokens.segmentedHeight,
          padding: const EdgeInsets.all(3),
          decoration: decoration,
          child: Stack(
            children: [
              if (n > 0)
                Positioned.fill(
                  child: AnimatedAlign(
                    alignment: pillAlignment,
                    duration: reducedMotion ? Duration.zero : const Duration(milliseconds: 180),
                    curve: const Cubic(0.2, 0.8, 0.2, 1),
                    child: FractionallySizedBox(
                      widthFactor: 1 / n,
                      heightFactor: 1,
                      child: Container(
                        key: settingsSegmentedPillKey,
                        decoration: BoxDecoration(
                          color: colors.accent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: Row(
                  children: [
                    for (final value in values)
                      Expanded(child: _normalSegment(context, value, reducedMotion)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _normalSegment(BuildContext context, T value, bool reducedMotion) {
    final colors = appColorsOf(context);
    final isSelected = value == selected;
    final label = labelOf(value);
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (!isSelected) AppHaptics.selectionClick();
            onChanged(value);
          },
          borderRadius: BorderRadius.circular(10),
          child: Center(
            child: AnimatedDefaultTextStyle(
              duration: reducedMotion ? Duration.zero : const Duration(milliseconds: 140),
              style: TextStyle(
                color: isSelected ? UiColors.onAccent(context) : colors.muted,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _verticalSegment(BuildContext context, T value) {
    final colors = appColorsOf(context);
    final isSelected = value == selected;
    final label = labelOf(value);
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: SizedBox(
        width: double.infinity,
        child: Material(
          color: isSelected ? colors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              if (!isSelected) AppHaptics.selectionClick();
              onChanged(value);
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 36),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.visible,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isSelected ? UiColors.onAccent(context) : colors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Switch row; [expanded] (slider/fields) takes no height while off.
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    super.key,
    required this.icon,
    required this.title,
    required this.note,
    required this.value,
    required this.onChanged,
    this.expanded,
    this.enabled = true,
  });
  final MinusicIconData icon;
  final String title;
  final String note;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget? expanded;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SettingsIcon(icon: icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(note, style: TextStyle(color: colors.muted, fontSize: 12, height: 1.45)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              UiSwitch(value: value, onChanged: enabled ? onChanged : null, semanticLabel: title),
            ],
          ),
          if (value && expanded != null) expanded!,
        ],
      ),
    );
  }
}

/// Thin slider row with value label; optimistic local value, saves on end.
/// Label/value sit above the slider so 2x text at 360dp never overflows.
class SettingsSliderRow extends StatefulWidget {
  const SettingsSliderRow({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.valueLabel,
    required this.onSave,
  });
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String Function(double) valueLabel;
  final ValueChanged<double> onSave;
  @override
  State<SettingsSliderRow> createState() => _SettingsSliderRowState();
}

class _SettingsSliderRowState extends State<SettingsSliderRow> with SingleTickerProviderStateMixin {
  double? _local;
  late final AnimationController _scaleController = AnimationController(vsync: this, value: 1);

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _pressScale(bool active) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _scaleController.value = 1;
      return;
    }
    if (active) {
      _scaleController.animateTo(1.04, duration: UiTokens.inline, curve: Curves.easeOut);
    } else {
      _scaleController.animateWith(
        AppSprings.sliderSimulation(from: _scaleController.value, to: 1.0),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    final value = (_local ?? widget.value).clamp(widget.min, widget.max);
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final label = Text(widget.label, style: TextStyle(color: colors.text, fontSize: 13));
    final amount = Text(
      widget.valueLabel(value),
      style: TextStyle(color: colors.accentFg, fontSize: 13, fontWeight: FontWeight.w700),
    );
    final slider = AnimatedBuilder(
      animation: _scaleController,
      builder: (context, child) =>
          Transform.scale(scale: reduced ? 1 : _scaleController.value, child: child),
      child: Slider(
        value: value,
        min: widget.min,
        max: widget.max,
        divisions: widget.divisions,
        label: widget.valueLabel(value),
        onChangeStart: (_) => _pressScale(true),
        onChanged: (v) {
          if (v != value) AppHaptics.selectionClick();
          setState(() => _local = v);
        },
        onChangeEnd: (v) {
          widget.onSave(v);
          setState(() => _local = null);
          _pressScale(false);
        },
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(13) > 15 ||
              Localizations.localeOf(context).languageCode != 'zh') {
            return Column(
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(child: label),
                    Flexible(child: amount),
                  ],
                ),
                slider,
              ],
            );
          }
          return Row(
            spacing: 12,
            children: [
              label,
              Expanded(child: slider),
              amount,
            ],
          );
        },
      ),
    );
  }
}

/// Themed text field used by settings subpages (semantic tokens, no bare
/// Material default visuals).
class SettingsInputField extends StatelessWidget {
  const SettingsInputField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.obscureText = false,
    this.onChanged,
  });
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool obscureText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        onChanged: onChanged,
        style: TextStyle(color: colors.text, fontSize: 13),
        autocorrect: false,
        enableSuggestions: !obscureText,
        keyboardType: obscureText ? TextInputType.visiblePassword : TextInputType.url,
        decoration: InputDecoration(
          labelText: label,
          helperText: hint,
          helperMaxLines: 4,
          helperStyle: TextStyle(color: colors.muted, fontSize: 11, height: 1.45),
          labelStyle: TextStyle(color: colors.muted, fontSize: 13),
          filled: true,
          fillColor: colors.surface,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide(color: colors.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide(color: colors.accent),
          ),
        ),
      ),
    );
  }
}

class SettingsPageHeader extends StatelessWidget {
  const SettingsPageHeader({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          UiIconButton(
            icon: MinusicIcons.back,
            plain: true,
            iconSize: 20,
            semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.maybePop(context),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.text,
                fontSize: 24,
                height: 1.3,
                letterSpacing: -0.55,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}
