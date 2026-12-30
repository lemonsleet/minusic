// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/ui/icons.dart';

/// Contract list row replacing bare Material `ListTile` in business pages
/// (AGENTS.md: no bare Material default visuals). Geometry follows
/// DESIGN.md §4/§6: min 56dp touch height (48 dense), R12 ink, semantic
/// text/muted colors, selected state uses accentSoft (not color alone:
/// callers also expose selected semantics / check affordance).
class AppListRow extends StatelessWidget {
  const AppListRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.dense = false,
    this.contentPadding,
    this.semanticLabel,
  });

  final Widget? leading;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool dense;
  final EdgeInsetsGeometry? contentPadding;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    final row = Container(
      constraints: BoxConstraints(minHeight: dense ? 48 : 56),
      padding: contentPadding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? colors.accentSoft.withValues(alpha: 0.55) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                DefaultTextStyle.merge(
                  style: TextStyle(color: colors.text, fontSize: 15, fontWeight: FontWeight.w500),
                  child: title,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  DefaultTextStyle.merge(
                    style: TextStyle(color: colors.muted, fontSize: 12),
                    child: subtitle!,
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
    if (onTap == null && onLongPress == null) return row;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress == null
              ? null
              : () {
                  AppHaptics.mediumImpact();
                  onLongPress!();
                },
          borderRadius: BorderRadius.circular(12),
          child: row,
        ),
      ),
    );
  }
}

/// Contract checkbox (24dp box, accent fill + white check, tristate dash).
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({super.key, required this.value, this.onChanged, this.semanticLabel});

  final bool? value;
  final ValueChanged<bool?>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    final checked = value == true;
    final mixed = value == null;
    final box = Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: checked || mixed ? colors.accent : Colors.transparent,
        border: Border.all(color: checked || mixed ? colors.accent : colors.muted, width: 1.6),
        borderRadius: BorderRadius.circular(6),
      ),
      child: checked
          ? const MinusicIcon(MinusicIcons.check, size: 16, color: Colors.white)
          : mixed
          ? const MinusicIcon(MinusicIcons.minus, size: 16, color: Colors.white)
          : null,
    );
    if (onChanged == null) return ExcludeSemantics(child: box);
    return Semantics(
      checked: checked,
      mixed: mixed,
      label: semanticLabel,
      child: InkWell(
        onTap: () => onChanged!(!(value ?? false)),
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(width: 48, height: 48, child: Center(child: box)),
      ),
    );
  }
}

/// Contract check row replacing `CheckboxListTile`.
class AppCheckRow extends StatelessWidget {
  const AppCheckRow({
    super.key,
    required this.label,
    this.subtitle,
    required this.value,
    this.tristate = false,
    this.onChanged,
    this.leadingIcon,
  });

  final String label;
  final String? subtitle;
  final bool? value;
  final bool tristate;
  final ValueChanged<bool?>? onChanged;
  final MinusicIconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    final checked = value == true;
    void toggle() {
      if (onChanged == null) return;
      if (tristate) {
        onChanged!(value == null ? true : (value! ? false : null));
      } else {
        onChanged!(!(value ?? false));
      }
    }

    return Semantics(
      checked: checked,
      mixed: value == null,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onChanged == null ? null : toggle,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: checked ? colors.accentSoft.withValues(alpha: 0.42) : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                ExcludeSemantics(child: AppCheckbox(value: value)),
                if (leadingIcon != null) ...[
                  const SizedBox(width: 4),
                  ExcludeSemantics(
                    child: MinusicIcon(leadingIcon!, size: 18, color: colors.accentFg),
                  ),
                ],
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ExcludeSemantics(
                        child: Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.text,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (subtitle != null)
                        ExcludeSemantics(
                          child: Text(
                            subtitle!,
                            style: TextStyle(color: colors.muted, fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Contract radio row replacing `RadioListTile`.
class AppRadioRow<T> extends StatelessWidget {
  const AppRadioRow({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    required this.title,
  });

  final T value;
  final T groupValue;
  final ValueChanged<T> onChanged;
  final Widget title;

  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    final selected = value == groupValue;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () {
            if (!selected) AppHaptics.selectionClick();
            onChanged(value);
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: selected ? colors.accentSoft.withValues(alpha: 0.45) : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? colors.accent : colors.muted,
                        width: 1.8,
                      ),
                    ),
                    child: selected
                        ? Center(
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: colors.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: title),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
