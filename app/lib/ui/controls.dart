// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/springs.dart';
import 'package:minusic/ui/tokens.dart';

/// Theme-aware switch. 46×28dp visual inside a 48dp touch target, semantics
/// on/off plus label; colors derive from [AppColors] accent and line tokens.
class UiSwitch extends StatelessWidget {
  const UiSwitch({
    super.key,
    required this.value,
    this.onChanged,
    required this.semanticLabel,
    this.dense = false,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    final enabled = onChanged != null;
    final track = !enabled
        ? UiColors.disabledSurface(context)
        : value
        ? colors.accent
        : colors.muted.withValues(alpha: 0.32);
    final thumb = value ? colors.surface : colors.surface;

    return Semantics(
      toggled: value,
      enabled: enabled,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        child: SizedBox(
          width: dense ? UiTokens.switchWidth + 12 : UiTokens.touchMin,
          height: dense ? UiTokens.switchHeight + 16 : UiTokens.touchMin,
          child: Center(
            child: AnimatedContainer(
              duration: UiTokens.motion(context, UiTokens.inline),
              width: UiTokens.switchWidth,
              height: UiTokens.switchHeight,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: track,
                borderRadius: BorderRadius.circular(UiTokens.switchHeight),
              ),
              child: AnimatedAlign(
                duration: UiTokens.motion(context, UiTokens.inline),
                curve: Curves.easeOut,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: UiTokens.switchHeight - 6,
                  height: UiTokens.switchHeight - 6,
                  decoration: BoxDecoration(
                    color: thumb,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: colors.text.withValues(alpha: 0.15),
                        blurRadius: 2,
                        offset: const Offset(0, 1),
                      ),
                    ],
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

/// Value-aware slider with numeric label, optional step, and a 48dp touch
/// height. The visual track is 5dp with an accent-filled played portion.
class UiSlider extends StatefulWidget {
  const UiSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.step,
    this.onPreview,
    this.formatValue,
    this.semanticLabel,
    this.enabled = true,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final double? step;

  /// Continuous drag feedback. onChanged still commits only on release.
  final ValueChanged<double>? onPreview;
  final String Function(double value)? formatValue;
  final String? semanticLabel;
  final bool enabled;

  @override
  State<UiSlider> createState() => _UiSliderState();
}

class _UiSliderState extends State<UiSlider> with SingleTickerProviderStateMixin {
  var _dragging = false;
  late double _preview;
  late final AnimationController _thumbScale = AnimationController(vsync: this, value: 1);

  @override
  void dispose() {
    _thumbScale.dispose();
    super.dispose();
  }

  bool get _reduced => MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  void _setDragging() {
    if (_reduced) {
      _thumbScale.value = 1;
      return;
    }
    _thumbScale.value = 1.05;
  }

  void _settleThumb([double velocity = 0]) {
    if (_reduced) {
      _thumbScale.value = 1;
      return;
    }
    _thumbScale.animateWith(
      AppSprings.sliderSimulation(
        from: _thumbScale.value,
        to: 1.0,
        velocity: AppSprings.clampVelocity(velocity / 1000),
      ),
    );
  }

  double get _value => _dragging ? _preview : widget.value;

  double get _fraction => widget.max == widget.min
      ? 0
      : ((_value - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);

  String _format(double value) => widget.formatValue?.call(value) ?? value.toStringAsFixed(1);

  double _snap(double value) {
    final step = widget.step;
    if (step == null || step <= 0) return value.clamp(widget.min, widget.max);
    final snapped = (widget.min + ((value - widget.min) / step).round() * step);
    return snapped.clamp(widget.min, widget.max);
  }

  void _update(Offset local, double width) {
    if (width <= 0) return;
    final fraction = (local.dx / width).clamp(0.0, 1.0);
    final value = _snap(widget.min + fraction * (widget.max - widget.min));
    if (widget.step != null && value != _preview) {
      AppHaptics.selectionClick();
    }
    setState(() => _preview = value);
  }

  @override
  void didUpdateWidget(covariant UiSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging) _preview = widget.value;
  }

  @override
  void initState() {
    super.initState();
    _preview = widget.value;
  }

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    final active = widget.enabled && widget.onChanged != null;
    final label = _format(_value);
    final track = colors.line.withValues(alpha: 0.7);
    final fill = active ? colors.accent : colors.muted.withValues(alpha: 0.4);

    return Semantics(
      slider: true,
      enabled: active,
      label: widget.semanticLabel,
      value: label,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.formatValue != null)
            Align(
              alignment: Alignment.centerRight,
              child: ExcludeSemantics(child: Text(label, style: UiTypography.secondary(context))),
            ),
          SizedBox(
            height: UiTokens.sliderHitHeight,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                void update(double dx) {
                  final clamped = dx.clamp(0.0, width);
                  _update(Offset(clamped, 0), width);
                }

                void commit([double velocity = 0]) {
                  if (!_dragging) return;
                  setState(() => _dragging = false);
                  _settleThumb(velocity);
                  if (active) widget.onChanged!(_snap(_preview));
                }

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: active
                      ? (details) {
                          setState(() => _dragging = true);
                          _setDragging();
                          update(details.localPosition.dx);
                        }
                      : null,
                  onTapUp: active ? (_) => commit() : null,
                  onTapCancel: active
                      ? () {
                          setState(() => _dragging = false);
                          _settleThumb();
                        }
                      : null,
                  onHorizontalDragStart: active
                      ? (details) {
                          setState(() => _dragging = true);
                          _setDragging();
                          update(details.localPosition.dx);
                        }
                      : null,
                  onHorizontalDragUpdate: active
                      ? (details) {
                          update(details.localPosition.dx);
                          widget.onPreview?.call(_preview);
                        }
                      : null,
                  onHorizontalDragEnd: active
                      ? (details) => commit(details.primaryVelocity ?? 0)
                      : null,
                  onHorizontalDragCancel: active ? () => commit() : null,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(
                        height: UiTokens.sliderTrackHeight,
                        decoration: BoxDecoration(
                          color: track,
                          borderRadius: BorderRadius.circular(UiTokens.sliderTrackHeight),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: _fraction,
                        child: Container(
                          height: UiTokens.sliderTrackHeight,
                          decoration: BoxDecoration(
                            color: fill,
                            borderRadius: BorderRadius.circular(UiTokens.sliderTrackHeight),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment(-1 + 2 * _fraction, 0),
                        child: AnimatedBuilder(
                          animation: _thumbScale,
                          builder: (context, child) => Transform.scale(
                            scale: _reduced ? 1 : _thumbScale.value,
                            child: child,
                          ),
                          child: Container(
                            width: UiTokens.sliderThumbSize,
                            height: UiTokens.sliderThumbSize,
                            decoration: BoxDecoration(
                              color: active ? colors.surface : colors.line,
                              shape: BoxShape.circle,
                              border: Border.all(color: fill, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: colors.text.withValues(alpha: 0.15),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Segment model for [UiSegmentedCapsule].
@immutable
class UiSegment<T> {
  const UiSegment({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final MinusicIconData? icon;
}

/// Segmented capsule control: selected segment uses accent fill + on-accent
/// foreground, unselected uses surface with a semantic line border.
class UiSegmentedCapsule<T> extends StatelessWidget {
  const UiSegmentedCapsule({
    super.key,
    required this.value,
    required this.segments,
    this.onChanged,
    this.semanticLabel,
    this.enabled = true,
  });

  final T value;
  final List<UiSegment<T>> segments;
  final ValueChanged<T>? onChanged;
  final String? semanticLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    final active = enabled && onChanged != null;

    return Semantics(
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.all(UiTokens.space1),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.line),
          borderRadius: BorderRadius.circular(UiTokens.radiusPill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final segment in segments)
              Flexible(
                fit: FlexFit.loose,
                child: UiPressable(
                  button: false,
                  selected: segment.value == value,
                  semanticLabel: segment.label,
                  onTap: active
                      ? () {
                          if (segment.value != value) AppHaptics.selectionClick();
                          onChanged!(segment.value);
                        }
                      : null,
                  builder: (context, pressed) {
                    final selected = segment.value == value;
                    final bg = !active
                        ? UiColors.disabledSurface(context)
                        : selected
                        ? colors.accent
                        : pressed
                        ? UiColors.pressed(context, colors.surface)
                        : Colors.transparent;
                    final fg = !active
                        ? colors.muted.withValues(alpha: 0.55)
                        : selected
                        ? UiColors.onAccent(context)
                        : colors.text;
                    return AnimatedContainer(
                      duration: UiTokens.motion(context, UiTokens.inline),
                      constraints: const BoxConstraints(
                        minHeight: UiTokens.chipHeight,
                        minWidth: 56,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: UiTokens.space3,
                        vertical: UiTokens.space2,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(UiTokens.radiusPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (segment.icon != null) ...[
                            MinusicIcon(segment.icon!, size: UiTokens.iconSizeSm, color: fg),
                            const SizedBox(width: UiTokens.space1 + 2),
                          ],
                          Flexible(
                            child: Text(
                              segment.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: UiTypography.body(context).copyWith(
                                color: fg,
                                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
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

/// Themed input field (hint, obscure, leading/trailing custom icons). Uses
/// only semantic tokens for fill, border, hint and text.
class UiTextField extends StatefulWidget {
  const UiTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.hint,
    this.label,
    this.semanticLabel,
    this.obscure = false,
    this.leading,
    this.trailing,
    this.errorText,
    this.helperText,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.readOnly = false,
    this.enabled = true,
    this.autofocus = false,
    this.keyboardType,
    this.maxLines = 1,
    this.textInputAction,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hint;
  final String? label;
  final String? semanticLabel;
  final bool obscure;
  final MinusicIconData? leading;
  final MinusicIconData? trailing;
  final String? errorText;
  final String? helperText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final bool readOnly;
  final bool enabled;
  final bool autofocus;
  final TextInputType? keyboardType;
  final int? maxLines;
  final TextInputAction? textInputAction;

  @override
  State<UiTextField> createState() => _UiTextFieldState();
}

class _UiTextFieldState extends State<UiTextField> {
  late bool _obscured = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final colors = UiColors.of(context);
    final borderRadius = BorderRadius.circular(UiTokens.radiusInput);
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    final decoration = InputDecoration(
      hintText: widget.hint,
      labelText: widget.label,
      counterText: '',
      filled: true,
      fillColor: Color.lerp(colors.surface, colors.accentSoft, 0.28),
      hintStyle: UiTypography.body(context).copyWith(color: colors.muted),
      labelStyle: UiTypography.body(context).copyWith(color: colors.muted),
      errorStyle: UiTypography.secondary(context).copyWith(color: colors.danger),
      helperStyle: UiTypography.secondary(context),
      errorText: widget.errorText,
      helperText: widget.helperText,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: UiTokens.space4,
        vertical: UiTokens.space3 + 2,
      ),
      prefixIcon: widget.leading == null
          ? null
          : Padding(
              padding: const EdgeInsetsDirectional.only(start: UiTokens.space3),
              child: MinusicIcon(widget.leading!, size: UiTokens.iconSizeMd, color: colors.muted),
            ),
      prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 48),
      suffixIcon: widget.obscure
          ? Builder(
              builder: (context) {
                final l10n = AppLocalizations.of(context)!;
                return UiIconButton(
                  icon: _obscured ? MinusicIcons.eye : MinusicIcons.eyeOff,
                  semanticLabel: _obscured ? l10n.showPassword : l10n.hidePassword,
                  iconSize: UiTokens.iconSizeMd,
                  onPressed: () => setState(() => _obscured = !_obscured),
                );
              },
            )
          : widget.trailing == null
          ? null
          : Padding(
              padding: const EdgeInsetsDirectional.only(end: UiTokens.space2),
              child: MinusicIcon(widget.trailing!, size: UiTokens.iconSizeMd, color: colors.muted),
            ),
      suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 48),
      enabledBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(
          color: hasError ? colors.danger.withValues(alpha: 0.8) : colors.line,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: hasError ? colors.danger : colors.accent, width: 1.6),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: colors.line.withValues(alpha: 0.5)),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: colors.danger.withValues(alpha: 0.8)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: colors.danger, width: 1.6),
      ),
    );

    return Semantics(
      label: widget.semanticLabel ?? widget.label,
      textField: true,
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        enabled: widget.enabled,
        readOnly: widget.readOnly,
        autofocus: widget.autofocus,
        obscureText: _obscured,
        keyboardType: widget.keyboardType,
        maxLines: widget.maxLines,
        textInputAction: widget.textInputAction,
        onTap: widget.onTap,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        style: UiTypography.body(context),
        cursorColor: colors.accent,
        decoration: decoration,
      ),
    );
  }
}
