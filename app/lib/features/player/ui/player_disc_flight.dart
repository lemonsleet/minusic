import 'dart:io';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/player/ui/holographic_charging_ring.dart';

const navDiscFlightKey = Key('nav-disc-flight');
const playerDiscFlightDuration = Duration(milliseconds: 420);

@immutable
class PlayerDiscFlightState {
  const PlayerDiscFlightState({this.active = false, this.destinationRect, this.epoch = 0});

  final bool active;
  final Rect? destinationRect;
  final int epoch;
}

/// Coordinates the disc-to-player morph that starts when the mini vinyl on a
/// non-player page is tapped. AppShell owns the flight animation; PlayerPage
/// reports its big-disc rect and hides the real disc until the flight lands.
class PlayerDiscFlightController extends Notifier<PlayerDiscFlightState> {
  @override
  PlayerDiscFlightState build() => const PlayerDiscFlightState();

  void begin() {
    state = PlayerDiscFlightState(active: true, epoch: state.epoch + 1);
  }

  void updateDestination(Rect rect) {
    if (!state.active || state.destinationRect == rect) return;
    state = PlayerDiscFlightState(active: true, destinationRect: rect, epoch: state.epoch);
  }

  void end() {
    if (!state.active) return;
    state = PlayerDiscFlightState(active: false, epoch: state.epoch);
  }
}

final playerDiscFlightProvider =
    NotifierProvider<PlayerDiscFlightController, PlayerDiscFlightState>(
      PlayerDiscFlightController.new,
    );

/// Visual used only during the flight: starts as the 56dp mini vinyl with its
/// inset circular cover and morphs into the player page's holographic glass ring
/// as it moves/grows so the flight lands seamlessly on the real stage visual.
class PlayerDiscFlightVisual extends StatelessWidget {
  const PlayerDiscFlightVisual({
    super.key,
    required this.size,
    required this.progress,
    required this.playing,
    required this.artworkPath,
  });

  final double size;
  final double progress;
  final bool playing;
  final String? artworkPath;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final smallOpacity = (1 - progress / 0.55).clamp(0.0, 1.0).toDouble();
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Keep the destination disc fully opaque underneath so the morph
          // never washes out to a translucent disc mid-flight.
          Opacity(
            opacity: progress <= 0 ? 0 : 1,
            child: HolographicChargingRing(
              size: size,
              isAnimating: playing,
              backgroundMode: HolographicBackgroundMode.pageGradientBlend,
              pageGradientColors: [
                Color.lerp(colors.background, colors.accentSoft, 0.58)!,
                Color.lerp(colors.background, colors.accentSoft, 0.18)!,
                colors.background,
              ],
              pageGradientRect: Offset.zero & MediaQuery.sizeOf(context),
              semanticsLabel: '',
            ),
          ),
          if (smallOpacity > 0)
            Positioned.fill(
              child: Opacity(
                opacity: smallOpacity,
                child: _MiniDiscLook(size: size, artworkPath: artworkPath, colors: colors),
              ),
            ),
        ],
      ),
    );
  }
}

class _MiniDiscLook extends StatelessWidget {
  const _MiniDiscLook({required this.size, required this.artworkPath, required this.colors});

  final double size;
  final String? artworkPath;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    final coverInset = size * (4 / 56);
    final path = artworkPath;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.vinyl,
        boxShadow: const [
          BoxShadow(color: Color(0x47101418), blurRadius: 22, offset: Offset(0, 6)),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(coverInset),
        child: ClipOval(
          child: path == null
              ? ColoredBox(color: colors.vinyl, child: const SizedBox.expand())
              : Image.file(
                  File(path),
                  fit: BoxFit.cover,
                  cacheWidth: 640,
                  cacheHeight: 640,
                  errorBuilder: (context, error, stackTrace) =>
                      ColoredBox(color: colors.vinyl, child: const SizedBox.expand()),
                ),
        ),
      ),
    );
  }
}
