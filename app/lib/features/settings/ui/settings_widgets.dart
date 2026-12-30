// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';
import 'package:minusic/shared/widgets/app_bottom_sheet.dart' show appInputDecoration;

/// Shared settings surfaces (2026-12-29 定版): group label with wide
/// letter-spacing, ~27dp group card, tinted circle icon (accent 11%),
/// segmented capsule, switch rows whose slider takes no height when off.

class SettingsGroupLabel extends StatelessWidget {
  const SettingsGroupLabel({super.key, required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Text(
        text,
        style: TextStyle(
          color: colors.muted,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.8,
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
            if (i > 0) Divider(height: 1, indent: 66, color: colors.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

class SettingsIcon extends StatelessWidget {
  const SettingsIcon({super.key, required this.icon});
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.11),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: colors.accentFg, size: 20),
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
  final IconData icon;
  final String title;
  final String note;
  final VoidCallback? onTap;
  final bool? expanded;
  final Color? trailingDotColor;
  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            SettingsIcon(icon: icon),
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
            if (trailingDotColor != null) ...[
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(color: trailingDotColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
            ],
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

/// Segmented capsule; selected segment fills with accent, white text.
/// Wraps to a column at large text so labels never truncate.
class SettingsSegmented<T> extends StatelessWidget {
  const SettingsSegmented({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });
  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
    Widget segment(T value) {
      final isSelected = value == selected;
      return Semantics(
        button: true,
        selected: isSelected,
        label: labelOf(value),
        child: Material(
          color: isSelected ? colors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onChanged(value),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
              child: Text(
                labelOf(value),
                textAlign: TextAlign.center,
                maxLines: largeText ? 2 : 1,
                overflow: largeText ? TextOverflow.visible : TextOverflow.ellipsis,
                style: TextStyle(
                  color: isSelected ? Colors.white : colors.muted,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.line.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: largeText
          ? Column(
              children: [
                for (final value in values)
                  Padding(padding: const EdgeInsets.only(bottom: 4), child: segment(value)),
              ],
            )
          : Row(children: [for (final value in values) Expanded(child: segment(value))]),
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
  final IconData icon;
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SettingsIcon(icon: icon),
              const SizedBox(width: 14),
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
                    Text(note, style: TextStyle(color: colors.muted, fontSize: 12, height: 1.35)),
                  ],
                ),
              ),
              Semantics(
                label: title,
                child: Switch(value: value, onChanged: enabled ? onChanged : null),
              ),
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

class _SettingsSliderRowState extends State<SettingsSliderRow> {
  double? _local;
  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    final value = (_local ?? widget.value).clamp(widget.min, widget.max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(widget.label, style: TextStyle(color: colors.muted, fontSize: 13)),
            ),
            const SizedBox(width: 8),
            Text(
              widget.valueLabel(value),
              style: TextStyle(color: colors.accentFg, fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        Slider(
          value: value,
          min: widget.min,
          max: widget.max,
          divisions: widget.divisions,
          label: widget.valueLabel(value),
          onChanged: (v) => setState(() => _local = v),
          onChangeEnd: (v) {
            widget.onSave(v);
            setState(() => _local = null);
          },
        ),
      ],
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
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        onChanged: onChanged,
        style: TextStyle(color: colors.text, fontSize: 15),
        decoration: appInputDecoration(context: context, labelText: label, helperText: hint),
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
    return Row(
      children: [
        BackButton(onPressed: () => Navigator.maybePop(context)),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.text, fontSize: 24, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 48),
      ],
    );
  }
}
