import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:holographic_ring/holographic_ring.dart';
import 'package:minusic/core/theme/app_theme.dart';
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

class PlayerRipple extends ConsumerWidget {
  const PlayerRipple({
    super.key,
    required this.size,
    required this.path,
    required this.playing,
    required this.label,
    required this.onTap,
  });
  final double size;
  final String? path;
  final bool playing;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(rippleSettingsProvider).value;
    double param(RippleParam p) => settings?[p] ?? p.initial;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final cover = ref.watch(playerCoverProvider(path)).value;
    final rhythm = reduced ? null : ref.watch(playerRhythmProvider);
    final colors = Theme.of(context).extension<AppColors>()!;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1 : .96, end: 1),
      duration: Duration(milliseconds: reduced ? 0 : 220),
      curve: const Cubic(.23, 1, .32, 1),
      builder: (context, value, child) =>
          Transform.scale(scale: value * param(RippleParam.scale), child: child),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (cover == null)
            ExcludeSemantics(
              child: Container(
                width: size * .55,
                height: size * .55,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [colors.accentSoft, colors.surface],
                  ),
                ),
                alignment: Alignment.center,
                child: MinusicIcon(MinusicIcons.music, size: size * .19, color: colors.accentFg),
              ),
            ),
          HolographicRing(
            style: HolographicRingStyle.waterRipple,
            size: size,
            backgroundImage: cover,
            introDuration: const Duration(milliseconds: 220),
            isAnimating: !reduced,
            animationSpeed: playing ? 1 : param(RippleParam.idle),
            rhythmAmount: param(RippleParam.rhythm),
            glowStrength: param(RippleParam.glow),
            waterRipple: WaterRippleConfig(
              edgeRange: param(RippleParam.edge),
              refractionStrength: param(RippleParam.refraction),
              waveSpeed: param(RippleParam.speed),
              particleDensity: param(RippleParam.density),
              particleBrightness: param(RippleParam.brightness),
              streakIntensity: param(RippleParam.streak),
            ),
            rhythm: playing ? rhythm : null,
            rhythmMode: HolographicRhythmMode.beatWave,
            semanticsLabel: label,
            // Playback commands already trigger the project haptic.
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}
