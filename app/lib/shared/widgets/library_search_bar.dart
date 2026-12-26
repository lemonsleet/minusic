// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';

const librarySearchBarKey = Key('library-search-bar');

/// Shared v1.10.0 search-box geometry: content width with an 18dp page
/// margin (16dp under 375dp), 52dp tall, 16dp radius, opaque surface. The
/// library home renders it as a read-only button and the search page as a
/// real [TextField]; both reuse this shell so entering search does not move
/// or resize the box, only the leading icon swaps search -> back in its
/// 48dp slot.
class LibrarySearchBar extends StatelessWidget {
  const LibrarySearchBar({
    super.key,
    required this.child,
    this.leadingIcon = Icons.search,
    this.onLeadingTap,
    this.leadingTooltip,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final IconData leadingIcon;
  final VoidCallback? onLeadingTap;
  final String? leadingTooltip;

  /// Whole-bar tap for the read-only (library) form.
  final VoidCallback? onTap;
  final String? semanticLabel;

  static double pageMargin(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 375 ? 16 : 18;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final margin = pageMargin(context);
    final bar = Container(
      key: librarySearchBarKey,
      height: 52,
      margin: EdgeInsets.symmetric(horizontal: margin),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.line),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            height: 52,
            child: onLeadingTap == null
                ? Icon(leadingIcon, color: colors.muted)
                : IconButton(
                    onPressed: onLeadingTap,
                    icon: Icon(leadingIcon, color: colors.muted),
                    tooltip: leadingTooltip,
                    style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                  ),
          ),
          Expanded(child: child),
        ],
      ),
    );
    if (onTap == null) return bar;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16), child: bar),
      ),
    );
  }
}

/// Read-only form used on the library home: hint text only, tap opens the
/// search page where the same shell becomes editable.
class LibrarySearchEntry extends StatelessWidget {
  const LibrarySearchEntry({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    return LibrarySearchBar(
      onTap: onTap,
      semanticLabel: l10n.searchTitle,
      child: ExcludeSemantics(
        child: Text(
          l10n.searchHint,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: colors.muted, fontSize: 15),
        ),
      ),
    );
  }
}
