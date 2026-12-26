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
const navActiveCapsuleKey = Key('nav-active-capsule');
const vinylRotationKey = Key('vinyl-rotation');
const plusTenKey = Key('plus-ten');
const minusTenKey = Key('minus-ten');

enum NavMode { root, detail, player }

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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final inPlayer = mode == NavMode.player;
    final root = mode == NavMode.root;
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
              // v1.10.0 base: 208x62 with an R34 cradle notch and cubic
              // bezier shoulders; hidden entirely on the player page.
              if (!inPlayer)
                Positioned.fill(
                  child: CustomPaint(
                    key: navShellKey,
                    painter: _NavBasePainter(
                      fill: colors.surface.withValues(alpha: 0.97),
                      stroke: const Color(0xCCCED6D9),
                    ),
                  ),
                ),
              Positioned(
                left: inPlayer ? -4 : 0,
                top: inPlayer ? -24 : 7,
                width: inPlayer ? 48 : 72,
                height: 48,
                child: _NavSlotButton(
                  key: navLeftKey,
                  label: leftLabel,
                  icon: inPlayer ? Icons.skip_previous : (root ? Icons.music_note : Icons.home),
                  active: root && libraryActive,
                  transport: inPlayer,
                  onTap: inPlayer ? onPrevious : (root ? onLibrary : onHome),
                ),
              ),
              Positioned(
                right: inPlayer ? -4 : 0,
                top: inPlayer ? -24 : 7,
                width: inPlayer ? 48 : 72,
                height: 48,
                child: rightLabel == null
                    ? const ExcludeSemantics(child: ExcludeFocus(child: SizedBox.shrink()))
                    : _NavSlotButton(
                        key: navRightKey,
                        label: rightLabel,
                        icon: inPlayer ? Icons.skip_next : Icons.person_outline,
                        active: root && mineActive,
                        transport: inPlayer,
                        onTap: inPlayer ? onNext : onMine,
                      ),
              ),
              Positioned(
                left: 76,
                top: -28,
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

/// Pure-icon side slot (v1.10.0): no visible text, no active dot. The
/// selected root tab gets a 44x34 accent capsule with a white 24dp icon;
/// the name lives in semantics only. Transport slots (player page) are
/// bare 48dp icons with no background or shadow.
class _NavSlotButton extends StatelessWidget {
  const _NavSlotButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.active = false,
    this.transport = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool active;
  final bool transport;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final color = transport
        ? colors.text
        : active
        ? colors.surface
        : colors.muted;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Center(
            child: Container(
              key: active && !transport ? navActiveCapsuleKey : null,
              width: transport ? 48 : 44,
              height: transport ? 48 : 34,
              decoration: BoxDecoration(
                color: active && !transport ? colors.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(17),
              ),
              child: Icon(icon, size: 24, color: color),
            ),
          ),
        ),
      ),
    );
  }
}

/// The 208x62 base outline from IMPLEMENTATION-HANDOFF section 5: top edge,
/// cubic-bezier shoulders (G1 tangent to the top edge and to the notch),
/// R34 cradle arc leaving a 6dp gap around the 56dp disc, R31 outer corners.
class _NavBasePainter extends CustomPainter {
  const _NavBasePainter({required this.fill, required this.stroke});

  final Color fill;
  final Color stroke;

  static Path basePath(Size size) {
    // Authored at 208x62; scale defensively if laid out differently.
    final sx = size.width / 208;
    final sy = size.height / 62;
    Offset at(double x, double y) => Offset(x * sx, y * sy);
    return Path()
      ..moveTo(at(42, 0).dx, 0)
      ..cubicTo(
        at(66, 0).dx,
        0,
        at(72.10, 12.43).dx,
        at(72.10, 12.43).dy,
        at(73.98, 15.96).dx,
        at(73.98, 15.96).dy,
      )
      ..arcToPoint(at(134.02, 15.96), radius: Radius.elliptical(34 * sx, 34 * sy), clockwise: false)
      ..cubicTo(at(135.90, 12.43).dx, at(135.90, 12.43).dy, at(142, 0).dx, 0, at(166, 0).dx, 0)
      ..lineTo(at(177, 0).dx, 0)
      ..arcToPoint(at(208, 31), radius: Radius.elliptical(31 * sx, 31 * sy))
      ..arcToPoint(at(177, 62), radius: Radius.elliptical(31 * sx, 31 * sy))
      ..lineTo(at(31, 62).dx, at(31, 62).dy)
      ..arcToPoint(at(0, 31), radius: Radius.elliptical(31 * sx, 31 * sy))
      ..arcToPoint(at(31, 0), radius: Radius.elliptical(31 * sx, 31 * sy))
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = basePath(size);
    canvas.drawShadow(path, const Color(0x33192B33), 12, false);
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _NavBasePainter oldDelegate) =>
      fill != oldDelegate.fill || stroke != oldDelegate.stroke;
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
    // Only while actually playing; pause freezes the angle (stop, no reset).
    final shouldSpin = widget.isPlaying && !reduced && _controller.duration != null;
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
