import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import 'dart:math' as math;

// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/features/library/ui/library_controller.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_disc_flight.dart';
import 'package:minusic/features/player/ui/player_providers.dart';
import 'package:minusic/features/player/ui/vinyl_disc.dart';
import 'package:minusic/features/player/ui/player_ripple.dart';
import 'package:minusic/features/player/ui/ripple_settings.dart';
import 'package:minusic/features/library/ui/cover_palette.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/shared/widgets/app_bottom_sheet.dart';
import 'package:minusic/shared/widgets/floating_nav_bar.dart' show navCenterKey, navPlayerButtonKey;
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/springs.dart';

const playerModeKey = Key('player-mode');
const playerFavoriteKey = Key('player-favorite');
const playerMoreKey = Key('player-more');
const playerTimeRowKey = Key('player-times');
const playerFeedbackKey = Key('player-feedback');
const playerTitleKey = Key('player-song-title');
const playerSourceKey = Key('player-source');
const playerBackKey = Key('player-back');
const playerPreviousKey = Key('player-previous');
const playerPlayKey = Key('player-play');
const playerNextKey = Key('player-next');
const playerQueueKey = Key('player-queue');
const playerQueueSheetKey = Key('player-queue-sheet');
const playerArtistKey = Key('player-song-artist');
const playerControlRowKey = Key('player-control-row');

class PlayerPage extends ConsumerStatefulWidget {
  const PlayerPage({super.key, this.locked = false});
  final bool locked;

  @override
  ConsumerState<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends ConsumerState<PlayerPage> with SingleTickerProviderStateMixin {
  final _discKey = GlobalKey();
  final _progressKey = GlobalKey();
  double? _dragPosition;
  String? _dragEntryId;
  Future<void> _armChain = Future.value();

  final _rippleKey = GlobalKey<PlayerRippleState>();
  double _swipe = 0;
  bool _slideRight = false;
  bool _swipeWasPlaying = false;
  double _pullOffset = 0;
  late final AnimationController _pullController = AnimationController(vsync: this);
  double _pullBegin = 0;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _pullController.addListener(() {
      if (!mounted) return;
      final value = _pullController.value.clamp(0.0, 1.0);
      setState(() => _pullOffset = _pullBegin * (1 - value));
    });
  }

  @override
  void dispose() {
    _pullController.dispose();
    super.dispose();
  }

  void _restorePull([double velocityY = 0]) {
    _pullController.stop();
    if (MediaQuery.disableAnimationsOf(context) || _pullOffset.abs() < 1e-6) {
      setState(() => _pullOffset = 0);
      return;
    }
    _pullBegin = _pullOffset;
    final velocity = AppSprings.clampVelocity(-velocityY / _pullBegin, max: 6);
    _pullController.value = 0;
    _pullController.animateWith(SpringSimulation(AppSprings.settle, 0, 1, velocity));
  }

  void _closePlayer() {
    if (_closing) return;
    _closing = true;
    _pullController.stop();
    Navigator.of(context).maybePop().then((popped) {
      if (mounted && !popped) {
        _closing = false;
        _restorePull();
      }
    });
  }

  bool _canPullStartAt(Offset globalPos) {
    // Exclude progress slider touch band and the tonearm region so dragging
    // those never pulls the whole page down.
    final sliderBox = _progressKey.currentContext?.findRenderObject() as RenderBox?;
    if (sliderBox != null && sliderBox.hasSize) {
      final r = sliderBox.localToGlobal(Offset.zero) & sliderBox.size;
      if (r.inflate(4).contains(globalPos)) return false;
    }
    if (!ref.read(legacyVinylProvider)) return true;
    final discBox = _discKey.currentContext?.findRenderObject() as RenderBox?;
    if (discBox != null && discBox.hasSize) {
      // VinylDisc root box is widened by 48dp overhang per side for tonearm
      // hit-testing; its HEIGHT equals the visual disc diameter.
      final size = discBox.size.height;
      final origin = discBox.localToGlobal(Offset.zero);
      final discLeft = origin.dx + (discBox.size.width - size) / 2;
      final armZone = Rect.fromLTWH(
        discLeft + size * 0.62,
        origin.dy - 16,
        size * 0.38 + 80,
        size + 32,
      );
      if (armZone.contains(globalPos)) return false;
    }
    return true;
  }

  void _onPullUpdate(double dy) {
    if (_closing) return;
    _pullController.stop();
    setState(() => _pullOffset = dy.clamp(0.0, 2400.0).toDouble());
  }

  void _onPullEnd(double velocityY) {
    if (_closing) return;

    if (_pullOffset > 110 || velocityY > 800) {
      _closePlayer();
    } else {
      _restorePull(velocityY);
    }
  }

  void _onPullCancel() {
    if (!_closing && _pullOffset != 0) _restorePull();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final state = ref.watch(playerUiControllerProvider);
    final baseTrack = state.track;
    final liveTrack = baseTrack == null ? null : ref.watch(liveTrackProvider(baseTrack.id)).value;
    final track = liveTrack ?? baseTrack;
    final legacy = ref.watch(legacyVinylProvider);
    final palette = legacy ? null : ref.watch(playerPaletteProvider(track?.artworkRef)).value;
    final displayingIncoming = state.snapshot.displayTrack != null;
    final isError = state.snapshot.status == PlaybackStatus.error;
    final durationMs = displayingIncoming
        ? (track?.durationMs ?? 0)
        : (state.snapshot.durationMs > 0 ? state.snapshot.durationMs : (track?.durationMs ?? 0));
    final positionMs = displayingIncoming || isError
        ? 0.0
        : (_dragPosition ?? state.snapshot.positionMs.toDouble()).clamp(
            0.0,
            math.max(1, durationMs).toDouble(),
          );
    final previewPositionMs = positionMs.round();
    final isPlaying =
        state.snapshot.status == PlaybackStatus.playing ||
        state.snapshot.status == PlaybackStatus.loading;
    final progressLabel = durationMs > 0
        ? l10n.progressLabel(_formatPosition(previewPositionMs), _formatPosition(durationMs))
        : _formatPosition(previewPositionMs);
    final playLabel = track == null
        ? l10n.openPlayerEmpty
        : (isPlaying ? l10n.pauseTrack(track.title) : l10n.playTrack(track.title));

    final page = PlayerEntrance(
      progress: durationMs > 0 ? positionMs / durationMs : 0,
      drag: _pullOffset,
      playing: isPlaying,
      artworkPath: track?.artworkRef,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: RawGestureDetector(
          behavior: HitTestBehavior.translucent,
          excludeFromSemantics: true,
          gestures: <Type, GestureRecognizerFactory>{
            if (track != null)
              _SongSwipeRecognizer: GestureRecognizerFactoryWithHandlers<_SongSwipeRecognizer>(
                () => _SongSwipeRecognizer(_canPullStartAt),
                (recognizer) {
                  recognizer
                    ..dragStartBehavior = DragStartBehavior.down
                    ..onStart = (_) {
                      _swipe = 0;
                      _swipeWasPlaying = state.snapshot.status == PlaybackStatus.playing;
                    }
                    ..onUpdate = (details) {
                      _swipe += details.delta.dx;
                      _rippleKey.currentState?.dragBy(details.delta.dx);
                    }
                    ..onEnd = (details) {
                      final speed = details.primaryVelocity ?? 0;
                      if (recognizer.cancelled ||
                          _closing ||
                          _dragPosition != null ||
                          (_swipe.abs() < 64 && speed.abs() < 600)) {
                        _rippleKey.currentState?.returnToCenter();
                        return;
                      }
                      final controls = ref.read(playerUiControllerProvider.notifier);
                      _slideRight = (_swipe == 0 ? speed : _swipe) > 0;
                      final change = _slideRight ? controls.swipeBack() : controls.next();
                      unawaited(
                        change.whenComplete(() {
                          // At a queue boundary there may be no track change to settle the drag.
                          if (mounted &&
                              ref.read(playerUiControllerProvider).track?.id == track.id) {
                            _rippleKey.currentState?.returnToCenter();
                          }
                        }),
                      );
                    };
                },
              ),
            if (!widget.locked)
              _PullDownRecognizer: GestureRecognizerFactoryWithHandlers<_PullDownRecognizer>(
                () => _PullDownRecognizer(
                  canStart: _canPullStartAt,
                  onStart: () {},
                  onDelta: _onPullUpdate,
                  onEnd: _onPullEnd,
                  onCancel: _onPullCancel,
                ),
                (_) {},
              ),
          },
          child: Transform.translate(
            offset: Offset(0, _pullOffset),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (!legacy)
                  AnimatedContainer(
                    duration: Duration(
                      milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 400,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: palette ?? defaultAlbumPalette,
                      ),
                    ),
                  )
                else ...[
                  ColoredBox(color: colors.vinyl),
                  if (track?.artworkRef != null)
                    Image.file(
                      File(track!.artworkRef!),
                      fit: BoxFit.cover,
                      cacheWidth: 1024,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0, .35, .65, 1],
                        colors: [
                          Color(0xAB07141C),
                          Color(0x2407141C),
                          Color(0xB3101B20),
                          Color(0xEE081217),
                        ],
                      ),
                    ),
                  ),
                ],
                Builder(
                  builder: (context) => SafeArea(
                    bottom: false,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final needsScroll =
                            MediaQuery.textScalerOf(context).scale(1) > 1.3 ||
                            constraints.maxHeight < 600;
                        final bottomPad =
                            playerButtonBottom + MediaQuery.viewPaddingOf(context).bottom;
                        final innerH = math.max(240.0, constraints.maxHeight - 10 - bottomPad);
                        Widget pad(Widget child) {
                          final controls = child.key == playerControlRowKey;
                          final header = child is _PlayerHeader;
                          return Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: header
                                  ? 10
                                  : controls
                                  ? 14
                                  : 25,
                            ),
                            child: header || controls ? child : PlayerReveal(child: child),
                          );
                        }

                        return SizedBox(
                          height: innerH + 10,
                          child: Padding(
                            padding: EdgeInsets.only(top: 10, bottom: bottomPad),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (widget.locked)
                                  const SizedBox(height: 48)
                                else
                                  pad(
                                    _PlayerHeader(
                                      l10n: l10n,
                                      origin: ref.watch(playbackOriginProvider),
                                      onClose: _closePlayer,
                                      onMore: track == null
                                          ? null
                                          : () => _showMore(context, l10n, track.id),
                                    ),
                                  ),
                                Expanded(
                                  child: LayoutBuilder(
                                    builder: (context, region) => Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        Expanded(
                                          child: legacy
                                              ? SingleChildScrollView(
                                                  physics: needsScroll
                                                      ? const ClampingScrollPhysics()
                                                      : const NeverScrollableScrollPhysics(),
                                                  child: Center(
                                                    child: VinylDisc(
                                                      key: _discKey,
                                                      size: _discSize(context, constraints),
                                                      playing:
                                                          state.snapshot.status ==
                                                          PlaybackStatus.playing,
                                                      artworkPath: track?.artworkRef,
                                                      semanticsLabel: track == null
                                                          ? l10n.openPlayerEmpty
                                                          : (isPlaying
                                                                ? l10n.pauseTrack(track.title)
                                                                : l10n.playTrack(track.title)),
                                                      progress: durationMs == 0
                                                          ? 0
                                                          : (positionMs / durationMs)
                                                                .clamp(0.0, 1.0)
                                                                .toDouble(),
                                                      onArmDragStart: () {
                                                        _dragEntryId =
                                                            state.snapshot.currentEntryId;
                                                      },
                                                      onArmCancel: () {
                                                        _dragEntryId = null;
                                                      },
                                                      onArmRelease: track == null
                                                          ? null
                                                          : (ratio) => _onArmRelease(ratio),
                                                    ),
                                                  ),
                                                )
                                              : PlayerRipple(
                                                  key: _rippleKey,
                                                  regionHeight: region.maxHeight,
                                                  playing:
                                                      track != null &&
                                                      (state.snapshot.status ==
                                                              PlaybackStatus.playing ||
                                                          (state.snapshot.status ==
                                                                  PlaybackStatus.loading &&
                                                              _swipeWasPlaying)),
                                                  track: track,
                                                  slideRight: _slideRight,
                                                ),
                                        ),
                                        if (state.actionFeedback != null ||
                                            state.snapshot.error != null ||
                                            state.snapshot.status == PlaybackStatus.deviceLost)
                                          ConstrainedBox(
                                            constraints: BoxConstraints(
                                              maxHeight: region.maxHeight * .45,
                                            ),
                                            child: SingleChildScrollView(
                                              child: _PlayerTopFeedbackColumn(
                                                feedback: state.actionFeedback != null
                                                    ? Semantics(
                                                        key: playerFeedbackKey,
                                                        liveRegion: true,
                                                        child: _InlineFeedback(
                                                          text: _feedbackText(
                                                            l10n,
                                                            state,
                                                            title: track?.title ?? '',
                                                          ),
                                                          actionLabel: state.canUndo
                                                              ? l10n.undo
                                                              : null,
                                                          onAction: state.canUndo
                                                              ? () => ref
                                                                    .read(
                                                                      playerUiControllerProvider
                                                                          .notifier,
                                                                    )
                                                                    .undo()
                                                              : null,
                                                        ),
                                                      )
                                                    : null,
                                                errorText:
                                                    (state.snapshot.error != null ||
                                                        state.snapshot.status ==
                                                            PlaybackStatus.deviceLost)
                                                    ? (state.snapshot.status ==
                                                              PlaybackStatus.deviceLost
                                                          ? l10n.deviceLost
                                                          : playbackErrorMessage(
                                                              l10n,
                                                              state.snapshot.error,
                                                            ))
                                                    : null,
                                                errorActionLabel:
                                                    state.snapshot.status ==
                                                        PlaybackStatus.deviceLost
                                                    ? l10n.resume
                                                    : l10n.retry,
                                                onErrorAction:
                                                    state.snapshot.status ==
                                                        PlaybackStatus.deviceLost
                                                    ? () => ref
                                                          .read(playerUiControllerProvider.notifier)
                                                          .togglePlay()
                                                    : () => ref
                                                          .read(playerUiControllerProvider.notifier)
                                                          .retry(),
                                              ),
                                            ),
                                          ),
                                        pad(
                                          Row(
                                            crossAxisAlignment: CrossAxisAlignment.center,
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      track?.title ?? l10n.openPlayerEmpty,
                                                      key: playerTitleKey,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      textAlign: TextAlign.left,
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 28,
                                                        fontWeight: FontWeight.w600,
                                                        height: 1.35,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      track == null
                                                          ? ''
                                                          : track.artistName.trim().isEmpty
                                                          ? l10n.unknownArtist
                                                          : track.artistName,
                                                      key: playerArtistKey,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      textAlign: TextAlign.left,
                                                      style: TextStyle(
                                                        color: Colors.white70,
                                                        fontSize: 15,
                                                        fontWeight: FontWeight.w400,
                                                        height: 1.4,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (!widget.locked)
                                                _PlayerIconButton(
                                                  key: playerFavoriteKey,
                                                  icon: state.isFavorite
                                                      ? MinusicIcons.heartFilled
                                                      : MinusicIcons.heart,
                                                  iconSize: 22,
                                                  label: state.isFavorite
                                                      ? l10n.favoriteStateOn(track?.title ?? '')
                                                      : l10n.favoriteStateOff(track?.title ?? ''),
                                                  selected: state.isFavorite,
                                                  favorite: true,
                                                  onTap: track == null
                                                      ? null
                                                      : () => ref
                                                            .read(
                                                              playerUiControllerProvider.notifier,
                                                            )
                                                            .toggleFavorite(),
                                                ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                      ],
                                    ),
                                  ),
                                ),
                                pad(
                                  KeyedSubtree(
                                    key: _progressKey,
                                    child: Semantics(
                                      label: progressLabel,
                                      child: SliderTheme(
                                        data: SliderThemeData(
                                          trackHeight: 4,
                                          activeTrackColor: const Color(0xffd4f0ff),
                                          inactiveTrackColor: Colors.white30,
                                          overlayColor: colors.accent.withValues(alpha: 0.12),
                                          thumbShape: _ProgressThumbShape(
                                            accent: const Color(0xff162b35),
                                            fill: const Color(0xffd4f0ff),
                                          ),
                                          overlayShape: const RoundSliderOverlayShape(
                                            overlayRadius: 20,
                                          ),
                                          trackShape: const RoundedRectSliderTrackShape(),
                                        ),
                                        child: Slider(
                                          value: durationMs == 0 ? 0 : positionMs,
                                          max: math.max(1, durationMs).toDouble(),
                                          onChanged:
                                              durationMs == 0 || displayingIncoming || isError
                                              ? null
                                              : (value) => setState(() => _dragPosition = value),
                                          onChangeEnd:
                                              durationMs == 0 || displayingIncoming || isError
                                              ? null
                                              : (value) async {
                                                  try {
                                                    await ref
                                                        .read(playerUiControllerProvider.notifier)
                                                        .seek(value.round());
                                                  } finally {
                                                    if (mounted) {
                                                      setState(() => _dragPosition = null);
                                                    }
                                                  }
                                                },
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                pad(
                                  SizedBox(
                                    key: playerTimeRowKey,
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _formatPosition(previewPositionMs),
                                          style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12,
                                            fontFeatures: const [FontFeature.tabularFigures()],
                                          ),
                                        ),
                                        if (durationMs > 0)
                                          Text(
                                            _formatTime(durationMs),
                                            style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12,
                                              fontFeatures: const [FontFeature.tabularFigures()],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                pad(
                                  Row(
                                    key: playerControlRowKey,
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      if (widget.locked)
                                        const SizedBox(width: 32)
                                      else
                                        _PlayerIconButton(
                                          key: playerModeKey,
                                          icon: _modeIcon(state.snapshot.mode),
                                          label: l10n.playbackMode(
                                            _modeLabel(l10n, state.snapshot.mode),
                                          ),
                                          selected: state.snapshot.mode != PlaybackMode.sequence,
                                          onTap: () => ref
                                              .read(playerUiControllerProvider.notifier)
                                              .cycleMode(),
                                        ),
                                      _PlayerIconButton(
                                        key: playerPreviousKey,
                                        icon: MinusicIcons.skipBack,
                                        label: l10n.previousTrack,
                                        onTap: track == null
                                            ? null
                                            : () {
                                                _slideRight = true;
                                                ref
                                                    .read(playerUiControllerProvider.notifier)
                                                    .previous();
                                              },
                                      ),
                                      Semantics(
                                        key: navCenterKey,
                                        button: true,
                                        enabled: true,
                                        label: track == null
                                            ? l10n.openPlayerEmpty
                                            : (isError ? l10n.retryTrack(track.title) : playLabel),
                                        onTap: _onMainPlayButton,
                                        child: ExcludeSemantics(
                                          child: _ButtonDuringFlight(
                                            child: _PlayerPlayButton(
                                              key: playerPlayKey,
                                              isPlaying: isPlaying,
                                              enabled: true,
                                              isError:
                                                  state.snapshot.status == PlaybackStatus.error,
                                              onTap: _onMainPlayButton,
                                            ),
                                          ),
                                        ),
                                      ),
                                      _PlayerIconButton(
                                        key: playerNextKey,
                                        icon: MinusicIcons.skipForward,
                                        label: l10n.nextTrack,
                                        onTap: track == null
                                            ? null
                                            : () {
                                                _slideRight = false;
                                                ref
                                                    .read(playerUiControllerProvider.notifier)
                                                    .next();
                                              },
                                      ),
                                      if (widget.locked)
                                        const SizedBox(width: 32)
                                      else
                                        _PlayerIconButton(
                                          key: playerQueueKey,
                                          icon: MinusicIcons.listMusic,
                                          label: l10n.currentPlaylist,
                                          onTap: track == null ? null : () => _showQueue(context),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                if (!legacy && !widget.locked)
                  Positioned(
                    left: 14 + MediaQuery.viewPaddingOf(context).left,
                    bottom: 10 + MediaQuery.viewPaddingOf(context).bottom,
                    child: _PlayerIconButton(
                      key: const Key('player-ripple-settings'),
                      icon: MinusicIcons.sliders,
                      label: l10n.rippleSettings,
                      onTap: () {
                        AppHaptics.lightImpact();
                        showAppBottomSheet<void>(
                          context: context,
                          barrierColor: Colors.black.withValues(alpha: .08),
                          builder: (_) => const RippleSettingsSheet(),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    return widget.locked ? Material(child: page) : page;
  }

  void _onMainPlayButton() {
    if (!mounted) return;
    final state = ref.read(playerUiControllerProvider);
    final controller = ref.read(playerUiControllerProvider.notifier);
    if (state.track == null) {
      if (widget.locked) return;
      unawaited(playAllMusicFromLibrary(context, mode: state.snapshot.mode));
      return;
    }
    if (state.snapshot.status == PlaybackStatus.error) {
      unawaited(controller.retry());
      return;
    }
    unawaited(controller.togglePlay());
  }

  /// Disc diameter: min(80% width, 324dp) per design; on short screens
  /// or at large text scales it shrinks so the bottom group still fits.
  double _discSize(BuildContext context, BoxConstraints constraints) {
    final byWidth = math.min(constraints.maxWidth * 0.80, 324.0);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    if (constraints.maxWidth <= 480 && textScale <= 1.3) return byWidth;
    return math.min(byWidth, math.max(168.0, constraints.maxHeight - 560));
  }

  /// Arm dropped on the disc -> cut directly to NEXT track (never seek).
  /// Arm dragged back out to rest -> pause (D7). Releases are serialized and
  /// verify the track entry did not change mid-drag.
  void _onArmRelease(double? ratio) {
    final dragEntryId = _dragEntryId;
    _dragEntryId = null;
    _armChain = _armChain.then((_) async {
      final controller = ref.read(playerUiControllerProvider.notifier);
      final live = ref.read(playerUiControllerProvider).snapshot;
      if (dragEntryId == null || live.currentEntryId != dragEntryId) return;
      if (ratio == null) {
        await controller.pauseExplicit();
      } else {
        await controller.next();
      }
    });
    unawaited(_armChain);
  }

  Future<void> _showQueue(BuildContext context) =>
      showAppBottomSheet<void>(context: context, builder: (_) => const _QueueSheet());

  String _feedbackText(AppLocalizations l10n, PlayerUiState state, {required String title}) {
    return switch (state.actionFeedback!) {
      PlayerActionFeedback.favorited => l10n.favorited(title),
      PlayerActionFeedback.unfavorited => l10n.unfavorited(title),
      PlayerActionFeedback.undone => l10n.undone,
      PlayerActionFeedback.playlistAdded => l10n.addedToPlaylist(state.feedbackPlaylistName ?? ''),
    };
  }

  String _modeLabel(AppLocalizations l10n, PlaybackMode mode) => switch (mode) {
    PlaybackMode.sequence => l10n.modeSequence,
    PlaybackMode.shuffle => l10n.modeShuffle,
    PlaybackMode.list => l10n.modeList,
    PlaybackMode.one => l10n.modeOne,
  };

  MinusicIconData _modeIcon(PlaybackMode mode) => switch (mode) {
    PlaybackMode.sequence => MinusicIcons.listOrdered,
    PlaybackMode.shuffle => MinusicIcons.shuffle,
    PlaybackMode.list => MinusicIcons.repeat,
    PlaybackMode.one => MinusicIcons.repeatOne,
  };

  Future<void> _showMore(BuildContext context, AppLocalizations l10n, String trackId) async {
    final action = await showAppBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SheetTitleRow(title: l10n.moreTrackActions),
              AppSheetActionRow(
                icon: MinusicIcons.listPlus,
                label: l10n.addToPlaylist,
                onTap: () => Navigator.of(sheetContext).pop('playlist'),
              ),
              AppSheetActionRow(
                icon: MinusicIcons.edit,
                label: l10n.editTrack,
                accent: true,
                onTap: () => Navigator.of(sheetContext).pop('edit'),
              ),
              AppSheetActionRow(
                icon: MinusicIcons.info,
                label: l10n.trackInfo,
                onTap: () => Navigator.of(sheetContext).pop('info'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted || action == null) return;
    if (action == 'playlist') {
      await _showPlaylistPicker(context);
      return;
    }
    final current = GoRouterState.of(context).uri.path;
    final prefix = current.startsWith('/mine') ? '/mine' : '/library';
    if (action == 'edit') {
      await context.push('$prefix/tracks/$trackId/edit');
    } else if (action == 'info') {
      await context.push('$prefix/tracks/$trackId');
    }
  }

  Future<void> _showPlaylistPicker(BuildContext context) =>
      showAppBottomSheet<void>(context: context, builder: (_) => const _PlaylistPicker());
}

class _PlayerTopFeedbackColumn extends StatelessWidget {
  const _PlayerTopFeedbackColumn({
    this.feedback,
    this.errorText,
    this.errorActionLabel,
    this.onErrorAction,
  });

  final Widget? feedback;
  final String? errorText;
  final String? errorActionLabel;
  final VoidCallback? onErrorAction;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ?feedback,
          if (errorText != null) ...[
            if (feedback != null) const SizedBox(height: 6),
            _InlineFeedback(
              text: errorText!,
              actionLabel: errorActionLabel,
              onAction: onErrorAction,
            ),
          ],
        ],
      ),
    );
  }
}

class _PlayerHeader extends StatelessWidget {
  const _PlayerHeader({
    required this.l10n,
    required this.origin,
    required this.onClose,
    required this.onMore,
  });
  final AppLocalizations l10n;
  final PlaybackOrigin origin;
  final VoidCallback onClose;
  final VoidCallback? onMore;

  String get _sourceName => switch (origin) {
    PlaybackOrigin.library => l10n.sourceMyLibrary,
    PlaybackOrigin.favorites => l10n.favoritesTitle,
    PlaybackOrigin.recent => l10n.recentTitle,
    PlaybackOrigin.playlist => l10n.playlistsTitle,
    PlaybackOrigin.search => l10n.sourceSearchResults,
    PlaybackOrigin.album => l10n.albumsTitle,
    PlaybackOrigin.artist => l10n.artistsTitle,
  };

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          _PlayerIconButton(
            key: playerBackKey,
            icon: MinusicIcons.chevronDown,
            iconSize: 24,
            label: l10n.back,
            onTap: onClose,
          ),
          Expanded(
            child: Column(
              key: playerSourceKey,
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  l10n.playingFrom,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.45),
                ),
                Text(
                  _sourceName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          _PlayerIconButton(
            key: playerMoreKey,
            icon: MinusicIcons.more,
            iconSize: 20,
            label: l10n.moreTrackActions,
            onTap: onMore,
          ),
        ],
      ),
    );
  }
}

class _SheetTitleRow extends StatelessWidget {
  const _SheetTitleRow({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(color: colors.text, fontWeight: FontWeight.w600),
      ),
    );
  }
}

String _formatPosition(int milliseconds) {
  if (milliseconds <= 0) return '0:00';
  return _formatTime(milliseconds);
}

String _formatTime(int milliseconds) {
  final totalSeconds = milliseconds ~/ 1000;
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

/// Borderless icon button for player controls: transparent Material at rest,
/// 48x48 touch target, Lucide vector icon. Selected state changes icon color
/// only (never a circular background fill).
class _PlayerIconButton extends StatelessWidget {
  const _PlayerIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.favorite = false,
    this.iconSize = 22,
  });

  final MinusicIconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final bool favorite;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final fg = !enabled
        ? Colors.white38
        : favorite && selected
        ? const Color(0xffff8790)
        : Colors.white;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: label,
      onTap: onTap,
      child: PlayerReveal(
        control: true,
        child: ExcludeSemantics(
          child: Tooltip(
            message: label,
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: MinusicIcon(icon, color: fg, size: iconSize),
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

/// The single 68dp solid accent play/pause button: it is what the bottom mini
/// disc becomes on the player page (keys: playerPlayKey + navPlayerButtonKey).
class _ButtonDuringFlight extends StatelessWidget {
  const _ButtonDuringFlight({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null || MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (_, inner) => Opacity(opacity: animation.isCompleted ? 1 : 0, child: inner),
    );
  }
}

class _PlayerPlayButton extends StatelessWidget {
  const _PlayerPlayButton({
    super.key,
    required this.isPlaying,
    required this.enabled,
    required this.isError,
    required this.onTap,
  });

  final bool isPlaying;
  final bool enabled;
  final bool isError;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        key: navPlayerButtonKey,
        width: playerButtonSize,
        height: playerButtonSize,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.accent.withValues(alpha: enabled ? 1 : 0.55),
          boxShadow: const [
            BoxShadow(color: Color(0x33101418), blurRadius: 16, offset: Offset(0, 6)),
          ],
        ),
        child: Center(
          child: MinusicIcon(
            isError
                ? MinusicIcons.rotateCcw
                : (!isPlaying ? MinusicIcons.play : MinusicIcons.pause),
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
    );
  }
}

class _QueueSheet extends ConsumerStatefulWidget {
  const _QueueSheet();

  @override
  ConsumerState<_QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends ConsumerState<_QueueSheet> {
  var _busy = false;

  Future<void> _pick(QueueEntry entry) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(playerUiControllerProvider.notifier).playQueueEntry(entry);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(QueueEntry entry, int entryCount) async {
    if (_busy || entryCount <= 1) return;
    setState(() => _busy = true);
    try {
      await ref.read(playerUiControllerProvider.notifier).removeQueueEntry(entry);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = appColorsOf(context);
    final state = ref.watch(playerUiControllerProvider);
    final isPlaying = state.snapshot.status == PlaybackStatus.playing;
    final queue = ref.read(playerUiControllerProvider.notifier).loadQueueEntries();
    final entries = queue.entries;
    final currentEntryId = state.snapshot.currentEntryId ?? queue.currentEntryId;
    return SafeArea(
      top: false,
      child: SizedBox(
        key: playerQueueSheetKey,
        height: MediaQuery.sizeOf(context).height * 0.62,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
              child: Text(
                l10n.currentPlaylistCount(entries.length),
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.text, fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 12),
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final isCurrent = entry.entryId == currentEntryId;
                  final canRemove = entries.length > 1 && !_busy;
                  return Container(
                    color: isCurrent ? colors.accentSoft : Colors.transparent,
                    child: Row(
                      children: [
                        Expanded(
                          child: TrackTile(
                            data: TrackTileData(
                              trackId: entry.track.id,
                              title: entry.track.title,
                              artistName: [
                                entry.track.artistName,
                                if ((entry.track.albumName ?? '').trim().isNotEmpty)
                                  entry.track.albumName!.trim(),
                              ].join(' · '),
                              availability: entry.track.availability,
                              artworkRef: entry.track.artworkRef,
                              trailingText: (entry.track.durationMs ?? 0) > 0
                                  ? _formatTime(entry.track.durationMs!)
                                  : null,
                            ),
                            isCurrent: isCurrent,
                            isPlaying: isPlaying,
                            onTap: _busy || isCurrent ? null : () => _pick(entry),
                          ),
                        ),
                        UiIconButton(
                          key: ValueKey('queue-remove-${entry.entryId}'),
                          icon: MinusicIcons.close,
                          iconSize: 18,
                          plain: true,
                          semanticLabel: l10n.removeFromQueue(entry.track.title),
                          onPressed: canRemove ? () => _remove(entry, entries.length) : null,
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

class _InlineFeedback extends StatelessWidget {
  const _InlineFeedback({required this.text, this.actionLabel, this.onAction});
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.opaqueSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.accent.withValues(alpha: 0.3)),
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 10)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.text, fontSize: 12.5),
            ),
          ),
          if (actionLabel != null)
            UiButton(label: actionLabel!, variant: UiButtonVariant.text, onPressed: onAction),
        ],
      ),
    );
  }
}

class _ProgressThumbShape extends SliderComponentShape {
  const _ProgressThumbShape({required this.accent, required this.fill});
  final Color accent;
  final Color fill;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(20, 20);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(
      center + const Offset(0, 2),
      8,
      Paint()
        ..color = accent.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(center, 8, Paint()..color = accent);
    canvas.drawCircle(center, 5.2, Paint()..color = fill);
  }
}

class _PlaylistPicker extends ConsumerStatefulWidget {
  const _PlaylistPicker();

  @override
  ConsumerState<_PlaylistPicker> createState() => _PlaylistPickerState();
}

class _PlaylistPickerState extends ConsumerState<_PlaylistPicker> {
  final _name = TextEditingController();
  var _submitting = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = appColorsOf(context);
    final playlists = ref.watch(playlistsProvider);
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.84),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SheetTitleRow(title: l10n.addToPlaylist),
              Flexible(
                child: playlists.when(
                  loading: () => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: LinearProgressIndicator(
                        color: colors.accent,
                        backgroundColor: colors.accentSoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  error: (_, _) => Padding(
                    padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                    child: Row(
                      children: [
                        Expanded(child: Text(l10n.playlistLoadFailed)),
                        UiButton(
                          label: l10n.retry,
                          variant: UiButtonVariant.text,
                          onPressed: () => ref.invalidate(playlistsProvider),
                        ),
                      ],
                    ),
                  ),
                  data: (items) => items.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
                          child: Text(l10n.noPlaylists, style: TextStyle(color: colors.muted)),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          padding: const EdgeInsets.only(bottom: 8),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final playlist = items[index];
                            return AppSheetActionRow(
                              icon: MinusicIcons.listMusic,
                              label: playlist.name,
                              subtitle: l10n.trackCount(playlist.itemCount),
                              enabled: !_submitting,
                              trailing: ExcludeSemantics(
                                child: MinusicIcon(
                                  MinusicIcons.plus,
                                  size: 18,
                                  color: colors.accentFg,
                                ),
                              ),
                              onTap: () => _addTo(playlist),
                            );
                          },
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.newPlaylist,
                      style: TextStyle(
                        color: colors.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _name,
                      textInputAction: TextInputAction.done,
                      decoration: appInputDecoration(context: context, hintText: l10n.playlistName),
                      onSubmitted: (_) => _createAndAdd(),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    UiButton(
                      label: l10n.create,
                      expanded: true,
                      onPressed: _submitting ? null : _createAndAdd,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addTo(PlaylistSummary playlist) async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(playerUiControllerProvider.notifier).addToPlaylist(playlist.id, playlist.name);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => _error = AppLocalizations.of(context)!.playlistLoadFailed);
    } finally {
      if (mounted && _submitting) setState(() => _submitting = false);
    }
  }

  Future<void> _createAndAdd() async {
    final name = _name.text.trim();
    if (name.isEmpty || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final id = await ref.read(playlistRepositoryProvider).createPlaylist(name);
      await ref.read(playerUiControllerProvider.notifier).addToPlaylist(id, name);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => _error = AppLocalizations.of(context)!.playlistLoadFailed);
    } finally {
      if (mounted && _submitting) setState(() => _submitting = false);
    }
  }
}

/// Vertical pull-down gesture recognizer that wins the arena as soon as a
/// downward-dominant drag passes slop (releasing inner ScrollView/InkWell),
/// and yields immediately to horizontal/tonearm or upward scroll intent.
class _PullDownRecognizer extends OneSequenceGestureRecognizer {
  _PullDownRecognizer({
    required this.canStart,
    required this.onStart,
    required this.onDelta,
    required this.onEnd,
    required this.onCancel,
  });

  final bool Function(Offset globalPosition) canStart;
  final VoidCallback onStart;
  final void Function(double totalDy) onDelta;
  final void Function(double velocityY) onEnd;
  final VoidCallback onCancel;

  int? _pointer;
  bool _accepted = false;
  late Offset _startPosition;
  late Offset _lastPosition;
  VelocityTracker? _velocityTracker;
  double _totalDx = 0;
  double _totalDy = 0;

  @override
  String get debugDescription => 'player-pull-down';

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_pointer != null || !canStart(event.position)) return;
    super.addAllowedPointer(event);
    _pointer = event.pointer;
    _startPosition = event.position;
    _lastPosition = event.position;
    _velocityTracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
    _totalDx = 0;
    _totalDy = 0;
    _accepted = false;
  }

  @override
  void handleNonAllowedPointer(PointerDownEvent event) {}

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _pointer) return;
    if (event is PointerMoveEvent) {
      _velocityTracker?.addPosition(event.timeStamp, event.position);
      final delta = event.position - _lastPosition;
      _lastPosition = event.position;
      if (_accepted) {
        onDelta((event.position.dy - _startPosition.dy).clamp(0.0, 2400.0).toDouble());
      } else {
        _totalDx += delta.dx;
        _totalDy += delta.dy;
        if (_totalDy < -kTouchSlop || _totalDx.abs() > _totalDy.abs()) {
          resolve(GestureDisposition.rejected);
          stopTrackingPointer(event.pointer);
        } else if (_totalDy > 24) {
          _accepted = true;
          onStart();
          resolve(GestureDisposition.accepted);
        }
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      var velocityY = 0.0;
      if (event is PointerUpEvent) {
        _velocityTracker?.addPosition(event.timeStamp, event.position);
        velocityY = _velocityTracker?.getVelocity().pixelsPerSecond.dy ?? 0.0;
      }
      final wasAccepted = _accepted;
      _resetTracking();
      resolve(GestureDisposition.rejected);
      if (wasAccepted) {
        if (event is PointerCancelEvent) {
          onCancel();
        } else {
          onEnd(velocityY);
        }
      }
    }
  }

  @override
  void acceptGesture(int pointer) {
    if (pointer == _pointer && !_accepted) {
      _accepted = true;
      onStart();
    }
  }

  @override
  void rejectGesture(int pointer) {
    if (pointer != _pointer) return;
    final wasAccepted = _accepted;
    _resetTracking();
    if (wasAccepted) onCancel();
  }

  void _resetTracking() {
    final p = _pointer;
    _pointer = null;
    _accepted = false;
    _velocityTracker = null;
    _totalDx = 0;
    _totalDy = 0;
    if (p != null) stopTrackingPointer(p);
  }

  @override
  bool isPointerAllowed(PointerDownEvent event) => super.isPointerAllowed(event);

  @override
  void didStopTrackingLastPointer(int pointer) {
    _pointer = null;
    _accepted = false;
    _velocityTracker = null;
    _totalDx = 0;
    _totalDy = 0;
  }
}

class _SongSwipeRecognizer extends HorizontalDragGestureRecognizer {
  _SongSwipeRecognizer(this.canStart);
  final bool Function(Offset) canStart;
  bool cancelled = false;

  // Flutter reports an accepted drag as onEnd even on pointer cancellation.
  @override
  void handleEvent(PointerEvent event) {
    cancelled = event is PointerCancelEvent;
    super.handleEvent(event);
  }

  @override
  bool isPointerAllowed(PointerEvent event) =>
      canStart(event.position) && super.isPointerAllowed(event);
}
