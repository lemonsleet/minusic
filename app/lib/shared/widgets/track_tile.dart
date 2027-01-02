import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/favorite_repository.dart';
import 'package:minusic/features/collections/data/history_repository.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_list_row.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/tokens.dart';

class FailedTrackScope extends InheritedNotifier<ValueNotifier<Set<String>>> {
  const FailedTrackScope({super.key, required super.notifier, required super.child});
  static bool contains(BuildContext context, String id) =>
      context.dependOnInheritedWidgetOfExactType<FailedTrackScope>()?.notifier?.value.contains(
        id,
      ) ??
      false;
}

class TrackFailureDetailsScope
    extends InheritedNotifier<ValueNotifier<Map<String, TrackFailureRecord>>> {
  const TrackFailureDetailsScope({super.key, required super.notifier, required super.child});

  static TrackFailureReason? reasonOf(BuildContext context, String id) => context
      .dependOnInheritedWidgetOfExactType<TrackFailureDetailsScope>()
      ?.notifier
      ?.value[id]
      ?.reason;
}

/// Returns a short localized failure label when [trackId] is currently marked failed.
String? trackFailureLabel(BuildContext context, AppLocalizations l10n, String trackId) {
  final reason = TrackFailureDetailsScope.reasonOf(context, trackId);
  if (reason != null) {
    return switch (reason) {
      TrackFailureReason.unsupportedFormat => l10n.failureUnsupportedFormat,
      TrackFailureReason.ioTemporary => l10n.failureIoTemporary,
      TrackFailureReason.sourceOffline => l10n.failureSourceOffline,
      TrackFailureReason.decodeFailed => l10n.trackUnplayable,
    };
  }
  return FailedTrackScope.contains(context, trackId) ? l10n.trackUnplayable : null;
}

/// The shape every track list feeds into [TrackTile], so favorites, recent,
/// playlists, artists and search all render the same row.
class TrackTileData {
  const TrackTileData({
    required this.trackId,
    required this.title,
    required this.artistName,
    required this.availability,
    this.artworkRef,
    this.trailingText,
  });

  final String trackId;
  final String title;
  final String artistName;
  final String availability;
  final String? artworkRef;
  final String? trailingText;

  bool get isPlayable => availability != 'revoked' && availability != 'removed';

  TrackTileData copyWith({String? trailingText}) => TrackTileData(
    trackId: trackId,
    title: title,
    artistName: artistName,
    availability: availability,
    artworkRef: artworkRef,
    trailingText: trailingText ?? this.trailingText,
  );

  factory TrackTileData.fromTrack(Track track) => TrackTileData(
    trackId: track.id,
    title: track.title,
    artistName: track.artistName,
    availability: track.availability,
    artworkRef: track.artworkRef,
  );

  factory TrackTileData.fromFavorite(FavoriteEntry entry) => TrackTileData(
    trackId: entry.trackId,
    title: entry.title,
    artistName: entry.artistName,
    availability: entry.availability,
    artworkRef: entry.artworkRef,
  );

  factory TrackTileData.fromHistory(HistoryEntry entry) => TrackTileData(
    trackId: entry.trackId,
    title: entry.title,
    artistName: entry.artistName,
    availability: entry.availability,
    artworkRef: entry.artworkRef,
  );

  factory TrackTileData.fromPlaylistItem(PlaylistItemView item) => TrackTileData(
    trackId: item.trackId,
    title: item.title,
    artistName: item.artistName,
    availability: item.availability,
    artworkRef: item.artworkRef,
  );
}

/// Presentational track row: artwork, single-line title, artist subtitle,
/// availability note, favorite marker and a menu affordance.
class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.data,
    this.onTap,
    this.onMenu,
    this.isFavorite = false,
    this.selecting = false,
    this.showSelectionCover = false,
    this.selected = false,
    this.onSelect,
    this.isCurrent = false,
    this.isPlaying = false,
  });

  final TrackTileData data;
  final VoidCallback? onTap;
  final VoidCallback? onMenu;
  final bool isFavorite;
  final bool selecting;
  final bool showSelectionCover;
  final bool selected;
  final VoidCallback? onSelect;

  /// Current queue track: cover vinyl scrim + equalizer bars, accent title
  /// (DESIGN.md current-playing row; no text badge).
  final bool isCurrent;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final subtitle = trackFailureLabel(context, l10n, data.trackId) ?? data.artistName;
    final trailing = <Widget>[
      if (data.trailingText != null)
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 96),
          child: Text(
            data.trailingText!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.muted, fontSize: 12),
          ),
        ),
      if (isFavorite)
        MinusicIcon(
          MinusicIcons.heartFilled,
          size: 18,
          color: colors.accent,
          semanticLabel: l10n.favoritesTitle,
        ),
      if (onMenu != null)
        UiIconButton(
          icon: MinusicIcons.more,
          plain: true,
          iconSize: 20,
          size: 48,
          onPressed: onMenu,
          semanticLabel: l10n.moreTrackActions,
          tooltip: l10n.moreTrackActions,
        ),
    ];
    return TrackSelectionHold(
      onHold: onSelect == null
          ? null
          : () {
              AppHaptics.mediumImpact();
              onSelect!();
            },
      child: AppListRow(
        contentPadding: selecting && showSelectionCover
            ? const EdgeInsets.symmetric(vertical: 8)
            : const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        selected: selected && selecting,
        leading: selecting
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppCheckbox(value: selected, onChanged: (_) => onSelect?.call()),
                  if (showSelectionCover)
                    _Artwork(data.artworkRef, isCurrent: isCurrent, isPlaying: isPlaying),
                ],
              )
            : _Artwork(data.artworkRef, isCurrent: isCurrent, isPlaying: isPlaying),
        title: Text(
          data.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: isCurrent ? TextStyle(color: colors.accentFg, fontWeight: FontWeight.w600) : null,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              subtitle.isEmpty ? l10n.unknownArtist : subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (data.availability != 'available')
              Text(
                _availabilityLabel(l10n, data.availability),
                style: TextStyle(color: colors.accent, fontSize: 12),
              ),
          ],
        ),
        trailing: trailing.isEmpty ? null : Row(mainAxisSize: MainAxisSize.min, children: trailing),
        onTap: onSelect == null ? onTap : (selecting ? onSelect : onTap),
      ),
    );
  }

  static String _availabilityLabel(AppLocalizations l10n, String availability) =>
      switch (availability) {
        'offline' => l10n.availabilityOffline,
        'revoked' => l10n.availabilityRevoked,
        'removed' => l10n.availabilityRemoved,
        'pending' => l10n.availabilityPending,
        _ => l10n.availabilityAvailable,
      };
}

class _Artwork extends StatelessWidget {
  const _Artwork(this.path, {this.isCurrent = false, this.isPlaying = false});

  final String? path;
  final bool isCurrent;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    final ref = path;
    final colors = Theme.of(context).extension<AppColors>()!;
    final cover = ref == null
        ? _fallbackCover(colors)
        : ClipRRect(
            borderRadius: BorderRadius.circular(UiTokens.radiusCover),
            child: Image.file(
              File(ref),
              width: 44,
              height: 44,
              cacheWidth: 144,
              cacheHeight: 144,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _fallbackCover(colors),
            ),
          );
    if (!isCurrent) return cover;
    return Stack(
      children: [
        cover,
        Positioned.fill(
          child: ExcludeSemantics(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0x80101418),
                borderRadius: BorderRadius.circular(UiTokens.radiusCover),
              ),
              child: Center(child: _EqualizerBars(playing: isPlaying)),
            ),
          ),
        ),
      ],
    );
  }

  static Widget _fallbackCover(AppColors colors) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: colors.accentSoft,
      borderRadius: BorderRadius.circular(UiTokens.radiusCover),
    ),
    alignment: Alignment.center,
    child: MinusicIcon(MinusicIcons.music, size: 22, color: colors.accentFg),
  );
}

/// 4 bars, 3dp wide, 2dp gap, max 16dp high; static heights when paused or
/// reduced-motion (DESIGN.md cover equalizer).
class _EqualizerBars extends StatefulWidget {
  const _EqualizerBars({required this.playing});
  final bool playing;

  @override
  State<_EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<_EqualizerBars> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _EqualizerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _sync() {
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (widget.playing && !reduced) {
      if (!_controller.isAnimating) _controller.repeat();
    } else if (_controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    const staticScales = [0.3, 0.8, 0.55, 1.0];
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(width: 2),
            Container(
              width: 3,
              height:
                  16 *
                  (widget.playing && !MediaQuery.disableAnimationsOf(context)
                      ? 0.25 +
                            0.75 *
                                (0.5 + 0.5 * math.sin((_controller.value + i * 0.18) * math.pi * 2))
                      : staticScales[i]),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Row selection competes with scrolling and tap in the gesture arena.
class TrackSelectionHold extends StatelessWidget {
  const TrackSelectionHold({super.key, required this.onHold, required this.child});
  final VoidCallback? onHold;
  final Widget child;

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    gestures: {
      if (onHold != null)
        _SelectionHold: GestureRecognizerFactoryWithHandlers<_SelectionHold>(
          _SelectionHold.new,
          (recognizer) => recognizer.onLongPress = onHold,
        ),
    },
    child: child,
  );
}

class _SelectionHold extends LongPressGestureRecognizer {
  _SelectionHold() : super(duration: const Duration(milliseconds: 450));

  @override
  void handlePrimaryPointer(PointerEvent event) {
    if (event is PointerMoveEvent && (event.position - initialPosition!.global).distance >= 10) {
      resolve(GestureDisposition.rejected);
      return;
    }
    super.handlePrimaryPointer(event);
  }
}
