import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:holographic_ring/holographic_ring.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/ui/cover_palette.dart';
import 'package:minusic/features/player/domain/playback_models.dart';
import 'package:minusic/features/player/ui/player_providers.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/features/player/ui/ripple_settings.dart';

/// Keep the old interaction available for regression builds only.
final legacyVinylProvider = Provider<bool>(
  (ref) => const bool.fromEnvironment('MINUSIC_LEGACY_VINYL'),
);

final playerPaletteProvider = FutureProvider.autoDispose.family<List<Color>, String?>(
  (ref, path) => coverPaletteFor(path),
);

/// A separate provider per path prevents late decodes replacing the current song.
final playerCoverProvider = FutureProvider.autoDispose.family<ui.Image?, String?>((
  ref,
  path,
) async {
  if (path == null || path.isEmpty) return null;
  ui.Codec? codec;
  try {
    final bytes = await File(path).readAsBytes();
    if (!ref.mounted) return null;
    codec = await ui.instantiateImageCodec(bytes, targetWidth: 768, allowUpscaling: false);
    if (!ref.mounted) return null;
    final image = (await codec.getNextFrame()).image;
    if (!ref.mounted) {
      image.dispose();
      return null;
    }
    ref.onDispose(image.dispose);
    return image;
  } on Exception {
    return null;
  } finally {
    codec?.dispose();
  }
});

final playerRhythmProvider = Provider.autoDispose<RhythmController>((ref) {
  final controller = RhythmController();
  ref.onDispose(controller.dispose);
  ref.listen(playerUiControllerProvider, (previous, next) {
    final track = next.track;
    if (track != null && (previous?.track?.id != track.id || previous?.track?.uri != track.uri)) {
      unawaited(
        controller.loadOfflineTrack(
          trackKey: track.id,
          uri: track.uri,
          durationMs: track.durationMs ?? next.snapshot.durationMs,
        ),
      );
    }
    controller.updatePosition(
      Duration(milliseconds: next.snapshot.positionMs),
      isPlaying: next.snapshot.status == PlaybackStatus.playing,
    );
  }, fireImmediately: true);
  return controller;
});

class PlayerRipple extends ConsumerStatefulWidget {
  const PlayerRipple({
    super.key,
    required this.regionHeight,
    required this.track,
    required this.playing,
    required this.slideRight,
  });

  final double regionHeight;
  final Track? track;
  final bool playing;
  final bool slideRight;

  @override
  ConsumerState<PlayerRipple> createState() => PlayerRippleState();
}

class PlayerRippleState extends ConsumerState<PlayerRipple> with SingleTickerProviderStateMixin {
  // Offset in page widths. The current and adjacent covers share this position.
  late final _offset = AnimationController(vsync: this, lowerBound: -1, value: 0);
  Track? _neighbor;

  void dragBy(double dx) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    final next = _offset.value + dx / context.size!.width;
    if (next.sign != _offset.value.sign) {
      final controls = ref.read(playerUiControllerProvider.notifier);
      setState(() => _neighbor = next == 0 ? null : controls.swipePreview(previous: next > 0));
    }
    _offset.value = next;
  }

  @override
  void didUpdateWidget(PlayerRipple oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track?.id == widget.track?.id) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _offset.value = 0;
      _neighbor = null;
      return;
    }
    // Swap the roles without moving either cover on the commit frame.
    _neighbor = oldWidget.track;
    _offset.value += widget.slideRight ? -1 : 1;
    returnToCenter(committed: true);
  }

  void returnToCenter({bool committed = false}) {
    final duration = committed ? 320 + (240 * _offset.value.abs()).round() : 320;
    _offset
        .animateTo(
          0,
          duration: Duration(milliseconds: duration),
          curve: Curves.easeOut,
        )
        .then((_) {
          if (mounted) setState(() => _neighbor = null);
        });
  }

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final scale = ref.watch(rippleSettingsProvider).value?[RippleParam.scale] ?? 1;
    return LayoutBuilder(
      builder: (context, bounds) {
        // Mirror the space used by the metadata above the slider. On very short
        // screens keep at least half the available height for the artwork. The
        // 10dp metadata-to-slider gap belongs to the centered region as well.
        final inset = math.min(widget.regionHeight - bounds.maxHeight + 10, bounds.maxHeight / 2);
        final side =
            math.max(0.0, math.min(bounds.maxWidth, bounds.maxHeight - inset) - 20) * scale;
        Widget cover(Track? track, {required bool current}) {
          return AnimatedBuilder(
            key: ValueKey(track?.id),
            animation: _offset,
            child: _TrackArtwork(
              key: ValueKey('cover-${track?.id}'),
              size: side,
              path: track?.artworkRef,
            ),
            builder: (context, child) {
              final x = reduced ? 0.0 : _offset.value;
              final page = current ? x : x - x.sign;
              return Transform.translate(offset: Offset(page * bounds.maxWidth, 0), child: child);
            },
          );
        }

        // Keep the shader above idle artwork for refraction, below sliding covers.
        final sliding = !reduced && (_neighbor != null || _offset.value != 0);
        final ripple = _RippleBackground(
          key: const ValueKey('player-ripple-background'),
          size: side,
          playing: widget.playing,
          path: widget.track?.artworkRef,
        );
        return Padding(
          padding: EdgeInsets.only(top: inset),
          child: ClipRect(
            child: Center(
              child: ExcludeSemantics(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (sliding) ripple,
                    if (!reduced && _neighbor != null) cover(_neighbor, current: false),
                    cover(widget.track, current: true),
                    if (!sliding) ripple,
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RippleBackground extends ConsumerWidget {
  const _RippleBackground({
    super.key,
    required this.size,
    required this.playing,
    required this.path,
  });

  final double size;
  final bool playing;
  final String? path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(rippleSettingsProvider).value;
    double param(RippleParam p) => settings?[p] ?? p.initial;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final cover = ref.watch(playerCoverProvider(path)).value;
    final rhythm = reduced || !playing ? null : ref.watch(playerRhythmProvider);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: playing ? 1 : 0),
      duration: reduced ? Duration.zero : const Duration(seconds: 1),
      curve: Curves.easeInOut,
      builder: (context, opacity, child) =>
          opacity == 0 ? const SizedBox.shrink() : Opacity(opacity: opacity, child: child),
      child: HolographicRing(
        style: HolographicRingStyle.waterRipple,
        size: size,
        backgroundImage: cover,
        introDuration: Duration.zero,
        isAnimating: playing && !reduced,
        rhythmAmount: param(RippleParam.rhythm),
        glowStrength: param(RippleParam.glow),
        waterRipple: WaterRippleConfig(
          tapRipple: true,
          edgeRange: param(RippleParam.edge),
          refractionStrength: param(RippleParam.refraction),
          waveSpeed: param(RippleParam.speed),
          particleDensity: param(RippleParam.density),
          particleBrightness: param(RippleParam.brightness),
          streakIntensity: param(RippleParam.streak),
        ),
        rhythm: rhythm,
        rhythmMode: HolographicRhythmMode.beatWave,
      ),
    );
  }
}

class _TrackArtwork extends ConsumerWidget {
  const _TrackArtwork({super.key, required this.size, required this.path});

  final double size;
  final String? path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cover = ref.watch(playerCoverProvider(path)).value;
    final colors = Theme.of(context).extension<AppColors>()!;
    // Match the shader's circular crop so the artwork stays still during fades.
    final diameter = size * 298 / 541;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: diameter,
            child: cover != null
                ? ClipOval(
                    child: RawImage(image: cover, fit: BoxFit.cover),
                  )
                : Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [colors.accentSoft, colors.surface],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: MinusicIcon(
                      MinusicIcons.music,
                      size: size * .19,
                      color: colors.accentFg,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
