import 'dart:io';
import 'dart:math' as math;

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/l10n/app_localizations.dart';

const navShellKey = Key('nav-shell');
const navLeftKey = Key('nav-left');
const navCenterKey = Key('nav-center');
const navRightKey = Key('nav-right');
const navActiveDotKey = Key('nav-active-dot');
const vinylRotationKey = Key('vinyl-rotation');
const plusTenKey = Key('plus-ten');
const minusTenKey = Key('minus-ten');

enum NavMode { root, detail, player, fab }

class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.mode,
    required this.libraryActive,
    required this.mineActive,
    required this.hasTrack,
    required this.isPlaying,
    required this.isLoading,
    required this.isUnavailable,
    required this.onLibrary,
    required this.onMine,
    required this.onHome,
    required this.onPrevious,
    required this.onNext,
    required this.onCenter,
    required this.trackTitle,
    this.artworkPath,
    this.progress = 0,
  });

  final NavMode mode;
  final bool libraryActive;
  final bool mineActive;
  final bool hasTrack;
  final bool isPlaying;
  final bool isLoading;
  final bool isUnavailable;
  final VoidCallback onLibrary;
  final VoidCallback onMine;
  final VoidCallback onHome;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onCenter;
  final String trackTitle;
  final String? artworkPath;

  /// Playback progress 0..1 drawn as the progress ring around mode-fab vinyl.
  final double progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    if (mode == NavMode.fab) return _buildFab(context, l10n, colors);
    final inPlayer = mode == NavMode.player;
    final root = mode == NavMode.root;
    final largeText = MediaQuery.textScalerOf(context).scale(12) > 18;
    final leftLabel = inPlayer
        ? l10n.previousTrack
        : root
        ? libraryActive
              ? '${l10n.navMusic}，已选中'
              : '${l10n.navMusic}，未选中'
        : l10n.navHome;
    final rightLabel = inPlayer
        ? l10n.nextTrack
        : root
        ? (mineActive ? '${l10n.navMine}，已选中' : '${l10n.navMine}，未选中')
        : null;
    final centerLabel = _centerLabel(l10n);
    final canTapCenter = root || (hasTrack && !isLoading && !isUnavailable);
    final centerTap = canTapCenter ? onCenter : null;

    return Padding(
      padding: EdgeInsets.only(bottom: 12 + MediaQuery.viewPaddingOf(context).bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          width: 208,
          height: 62,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  key: navShellKey,
                  decoration: BoxDecoration(
                    color: colors.surface.withValues(alpha: 0.97),
                    borderRadius: BorderRadius.circular(31),
                    border: Border.all(color: const Color(0xCCCED6D9)),
                    boxShadow: const [
                      BoxShadow(color: Color(0x33192B33), blurRadius: 34, offset: Offset(0, 12)),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: inPlayer ? 12 : 0,
                top: inPlayer ? -4 : (largeText ? 2 : 6),
                width: inPlayer ? 48 : 72,
                height: inPlayer ? 48 : (largeText ? 58 : 50),
                child: _NavSlotButton(
                  key: navLeftKey,
                  label: leftLabel,
                  icon: inPlayer ? Icons.skip_previous : (root ? Icons.music_note : Icons.home),
                  text: inPlayer ? null : (root ? l10n.navMusic : l10n.navHome),
                  active: root && libraryActive,
                  transport: inPlayer,
                  onTap: inPlayer ? onPrevious : (root ? onLibrary : onHome),
                ),
              ),
              Positioned(
                right: inPlayer ? 12 : 0,
                top: inPlayer ? -4 : (largeText ? 2 : 6),
                width: inPlayer ? 48 : 72,
                height: inPlayer ? 48 : (largeText ? 58 : 50),
                child: rightLabel == null
                    ? const ExcludeSemantics(child: ExcludeFocus(child: SizedBox.shrink()))
                    : _NavSlotButton(
                        key: navRightKey,
                        label: rightLabel,
                        icon: inPlayer ? Icons.skip_next : Icons.person_outline,
                        text: inPlayer ? null : l10n.navMine,
                        active: root && mineActive,
                        transport: inPlayer,
                        onTap: inPlayer ? onNext : onMine,
                      ),
              ),
              Positioned(
                left: 76,
                top: -8,
                width: 56,
                height: 56,
                child: FocusableActionDetector(
                  enabled: canTapCenter,
                  shortcuts: const {
                    SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
                    SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
                  },
                  actions: {
                    ActivateIntent: CallbackAction<ActivateIntent>(
                      onInvoke: (_) {
                        centerTap?.call();
                        return null;
                      },
                    ),
                  },
                  child: Semantics(
                    key: navCenterKey,
                    button: true,
                    enabled: canTapCenter,
                    label: centerLabel,
                    onTap: centerTap,
                    child: _VinylButton(
                      mode: mode,
                      hasTrack: hasTrack,
                      isPlaying: isPlaying,
                      isLoading: isLoading,
                      isUnavailable: isUnavailable,
                      artworkPath: artworkPath,
                      trackTitle: trackTitle,
                      onTap: centerTap,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// mode-fab (IMPLEMENTATION-HANDOFF.md:31): only the 56dp vinyl and its
  /// progress ring are shown at the original center anchor; base and side slots
  /// are omitted from both the focus and semantics trees.
  Widget _buildFab(BuildContext context, AppLocalizations l10n, AppColors colors) {
    final centerLabel = _centerLabel(l10n);
    final canTapCenter = hasTrack && !isLoading && !isUnavailable;
    final centerTap = canTapCenter ? onCenter : null;
    return Padding(
      padding: EdgeInsets.only(bottom: 12 + MediaQuery.viewPaddingOf(context).bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          width: 72,
          height: 64,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              ExcludeSemantics(
                child: IgnorePointer(
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: CustomPaint(
                      painter: _ProgressRingPainter(
                        progress: progress,
                        trackColor: Color.lerp(colors.surface, colors.text, 0.18)!,
                        progressColor: colors.accent,
                      ),
                    ),
                  ),
                ),
              ),
              FocusableActionDetector(
                enabled: canTapCenter,
                shortcuts: const {
                  SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
                  SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
                },
                actions: {
                  ActivateIntent: CallbackAction<ActivateIntent>(
                    onInvoke: (_) {
                      centerTap?.call();
                      return null;
                    },
                  ),
                },
                child: Semantics(
                  key: navCenterKey,
                  button: true,
                  enabled: canTapCenter,
                  label: centerLabel,
                  onTap: centerTap,
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: _VinylButton(
                      mode: NavMode.fab,
                      hasTrack: hasTrack,
                      isPlaying: isPlaying,
                      isLoading: isLoading,
                      isUnavailable: isUnavailable,
                      artworkPath: artworkPath,
                      trackTitle: trackTitle,
                      onTap: centerTap,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _centerLabel(AppLocalizations l10n) {
    if (!hasTrack) return l10n.openPlayerEmpty;
    if (mode == NavMode.root) {
      return l10n.openPlayerForState(trackTitle, isPlaying ? l10n.nowPlaying : l10n.pausedState);
    }
    if (isLoading) return l10n.loadingTrack(trackTitle);
    if (isUnavailable) return l10n.unavailableTrack(trackTitle);
    return isPlaying ? l10n.pauseTrack(trackTitle) : l10n.playTrack(trackTitle);
  }
}

class _NavSlotButton extends StatelessWidget {
  const _NavSlotButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.text,
    this.active = false,
    this.transport = false,
  });

  final String label;
  final IconData icon;
  final String? text;
  final VoidCallback? onTap;
  final bool active;
  final bool transport;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final color = active ? colors.text : colors.muted;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: transport ? 48 : 72,
            height: transport ? 48 : null,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: transport ? 24 : 20, color: color),
                    if (text != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        text!,
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ],
                ),
                if (active)
                  Positioned(
                    bottom: 1,
                    child: Container(
                      key: navActiveDotKey,
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(color: colors.accent, shape: BoxShape.circle),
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

class _VinylButton extends StatefulWidget {
  const _VinylButton({
    required this.mode,
    required this.hasTrack,
    required this.isPlaying,
    required this.isLoading,
    required this.isUnavailable,
    required this.trackTitle,
    required this.onTap,
    this.artworkPath,
  });

  final NavMode mode;
  final bool hasTrack;
  final bool isPlaying;
  final bool isLoading;
  final bool isUnavailable;
  final String trackTitle;
  final VoidCallback? onTap;
  final String? artworkPath;

  @override
  State<_VinylButton> createState() => _VinylButtonState();
}

class _VinylButtonState extends State<_VinylButton>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _VinylButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _sync();
    } else {
      _controller.stop();
    }
  }

  void _sync() {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final spinWhenPaused = widget.mode != NavMode.fab;
    final shouldSpin =
        widget.hasTrack &&
        (widget.isPlaying || spinWhenPaused) &&
        !reduced &&
        _controller.duration != null;
    if (shouldSpin) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final playerMode = widget.mode == NavMode.player;
    return ExcludeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Ink(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: playerMode ? colors.accent : colors.vinyl,
            boxShadow: const [
              BoxShadow(color: Color(0x2E000000), blurRadius: 8, offset: Offset(0, 2)),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) => Transform.rotate(
                      key: vinylRotationKey,
                      angle: _controller.value * math.pi * 2,
                      child: child,
                    ),
                    child: ClipOval(
                      child: Opacity(
                        opacity: playerMode ? 0.2 : 1,
                        child: widget.artworkPath == null
                            ? ColoredBox(color: colors.vinyl, child: const SizedBox.expand())
                            : Image.file(
                                File(widget.artworkPath!),
                                fit: BoxFit.cover,
                                cacheWidth: 168,
                                cacheHeight: 168,
                                errorBuilder: (context, error, stackTrace) =>
                                    ColoredBox(color: colors.vinyl, child: const SizedBox.expand()),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              if (playerMode)
                Icon(
                  widget.isPlaying ? Icons.pause : Icons.play_arrow,
                  color: colors.surface,
                  size: 28,
                )
              else if (!widget.hasTrack)
                Icon(Icons.album, color: colors.surface.withValues(alpha: 0.72), size: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 2.6;
    const radius = 30.5;
    final center = Offset(size.width / 2, size.height / 2);
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, trackPaint);
    final clamped = progress.clamp(0.0, 1.0).toDouble();
    if (clamped <= 0) return;
    final arcPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      clamped * math.pi * 2,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor;
}
