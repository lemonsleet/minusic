import 'dart:ui' show ImageFilter;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/tokens.dart';

const Key sharedSearchFieldKey = Key('shared-search-field');
const Key searchShellKey = Key('search-bar-shell-box');
const Key sharedSearchBackKey = Key('shared-search-back');
const Key sharedSearchClearKey = Key('shared-search-clear');

/// Shared search box geometry for library entry and search page (DESIGN.md §6):
/// height 52dp (76dp at 2x text), radius 24, left 48dp slot (search <-> back
/// crossfade), 48dp clear slot when text is non-empty. Typing only rebuilds the
/// trailing clear button via ValueListenableBuilder, never the TextField.
class SearchBarShell extends StatefulWidget {
  const SearchBarShell({
    super.key,
    required this.inSearchMode,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onTap,
    this.onBack,
    this.autofocus = false,
    this.focusedOverride,
    this.homeV5 = false,
  });

  final bool inSearchMode;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final VoidCallback? onBack;
  final bool autofocus;
  final bool? focusedOverride;

  /// Library home V5 entry capsule: 28 radius, translucent surface over blur,
  /// 17dp horizontal padding, 21dp text-color search icon and 15dp muted text.
  final bool homeV5;

  @override
  State<SearchBarShell> createState() => _SearchBarShellState();
}

class _SearchBarShellState extends State<SearchBarShell> {
  bool _hasText = false;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _hasText = widget.controller?.text.isNotEmpty ?? false;
    widget.controller?.addListener(_onText);
    widget.focusNode?.addListener(_onFocus);
    _focused = widget.focusNode?.hasFocus ?? false;
  }

  @override
  void didUpdateWidget(covariant SearchBarShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onText);
      widget.controller?.addListener(_onText);
      _hasText = widget.controller?.text.isNotEmpty ?? false;
    }
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_onFocus);
      widget.focusNode?.addListener(_onFocus);
      _focused = widget.focusNode?.hasFocus ?? false;
    }
  }

  void _onText() {
    final next = widget.controller?.text.isNotEmpty ?? false;
    if (next != _hasText && mounted) setState(() => _hasText = next);
  }

  void _onFocus() {
    final next = widget.focusNode?.hasFocus ?? false;
    if (next != _focused && mounted) setState(() => _focused = next);
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onText);
    widget.focusNode?.removeListener(_onFocus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final largeText = MediaQuery.textScalerOf(context).scale(15) >= 26;
    final boxHeight = largeText ? 76.0 : 52.0;
    if (widget.homeV5 && !widget.inSearchMode) {
      final inner = Container(
        key: searchShellKey,
        height: boxHeight,
        decoration: BoxDecoration(
          color: UiColors.cardFill(context),
          border: Border.all(color: UiColors.cardLine(context)),
          borderRadius: BorderRadius.circular(24),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 17),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: SizedBox(
                          width: 22,
                          height: 24,
                          child: Center(
                            child: MinusicIcon(MinusicIcons.search, size: 21, color: colors.text),
                          ),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          l10n.searchLibraryEntry,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            color: colors.muted,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      return Semantics(
        button: true,
        label: l10n.searchLibraryEntry,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 11, sigmaY: 11),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: BorderRadius.circular(24),
                child: ExcludeSemantics(child: inner),
              ),
            ),
          ),
        ),
      );
    }
    final hintColor = isDark ? colors.muted : const Color(0xFF52616A);
    final borderColor =
        widget.focusedOverride == true || (widget.focusedOverride == null && _focused)
        ? colors.accent
        : UiColors.cardLine(context);

    Widget lead;
    if (widget.inSearchMode) {
      lead = UiIconButton(
        key: sharedSearchBackKey,
        onPressed: widget.onBack,
        icon: MinusicIcons.back,
        iconSize: 20,
        plain: true,
        semanticLabel: l10n.backToLibrary,
        tooltip: l10n.backToLibrary,
      );
    } else {
      lead = ExcludeSemantics(
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(child: MinusicIcon(MinusicIcons.search, size: 20, color: colors.muted)),
        ),
      );
    }

    Widget middle;
    if (!widget.inSearchMode) {
      middle = Expanded(
        child: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Text(
            l10n.searchHint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 15, color: hintColor, fontWeight: FontWeight.w400),
          ),
        ),
      );
    } else {
      middle = Expanded(
        child: SizedBox(
          height: largeText ? 70 : 48,
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextField(
              key: sharedSearchFieldKey,
              controller: widget.controller,
              focusNode: widget.focusNode,
              autofocus: widget.autofocus,
              onChanged: widget.onChanged,
              textInputAction: TextInputAction.search,
              style: TextStyle(fontSize: 15, color: colors.text),
              cursorColor: colors.accent,
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.only(right: 8),
                hintText: l10n.searchHint,
                hintStyle: TextStyle(fontSize: 15, color: hintColor),
              ),
            ),
          ),
        ),
      );
    }

    final inner = Container(
      key: searchShellKey,
      height: boxHeight,
      decoration: BoxDecoration(
        color: UiColors.cardFill(context),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          children: [
            lead,
            const SizedBox(width: 4),
            middle,
            if (widget.inSearchMode && _hasText)
              UiIconButton(
                key: sharedSearchClearKey,
                onPressed: () {
                  widget.controller?.clear();
                  widget.onChanged?.call('');
                },
                icon: MinusicIcons.close,
                iconSize: 20,
                plain: true,
                semanticLabel: l10n.clearSearch,
                tooltip: l10n.clearSearch,
              )
            else if (!widget.inSearchMode || !_hasText)
              const SizedBox(width: 6),
          ],
        ),
      ),
    );

    if (!widget.inSearchMode) {
      return Semantics(
        button: true,
        label: l10n.searchHint,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(24),
            child: ExcludeSemantics(child: inner),
          ),
        ),
      );
    }
    return inner;
  }
}
