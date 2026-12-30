import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Large-title pull/scroll metrics for Library / Mine / Settings
/// (MOTION.md 页面下拉顶部回弹（大标题页）).
class LargeTitleMotionController extends ChangeNotifier {
  static const double maxPull = 48;
  static const double maxScale = 1.06;
  static const double scrollFadeDistance = 40;

  double _pull = 0;
  double _scrollOffset = 0;

  double get pull => _pull;
  double get scrollOffset => _scrollOffset;

  double get pullProgress => (_pull / maxPull).clamp(0.0, 1.0);
  double get scale => 1 + (maxScale - 1) * pullProgress;
  double get opacity =>
      (1 - pullProgress) * (1 - (_scrollOffset / scrollFadeDistance).clamp(0.0, 1.0));

  void updateFromMetrics(ScrollMetrics metrics) {
    if (metrics.axis != Axis.vertical) return;
    updateFromScroll(pixels: metrics.pixels, minScrollExtent: metrics.minScrollExtent);
  }

  void updateFromScroll({required double pixels, double minScrollExtent = 0}) {
    final nextPull = math.max(0.0, minScrollExtent - pixels).clamp(0.0, maxPull).toDouble();
    final nextScroll = math.max(0.0, pixels - minScrollExtent);
    if (nextPull == _pull && nextScroll == _scrollOffset) return;
    _pull = nextPull;
    _scrollOffset = nextScroll;
    notifyListeners();
  }

  void reset() {
    if (_pull == 0 && _scrollOffset == 0) return;
    _pull = 0;
    _scrollOffset = 0;
    notifyListeners();
  }
}

/// Provides the nearest [LargeTitleMotionController] to descendants.
class LargeTitleScope extends InheritedNotifier<LargeTitleMotionController> {
  const LargeTitleScope({
    super.key,
    required LargeTitleMotionController controller,
    required super.child,
  }) : super(notifier: controller);

  static LargeTitleMotionController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LargeTitleScope>()?.notifier;
}

/// Listens to the primary vertical scrollable under [child] and publishes
/// pull/scroll metrics to descendants.
class LargeTitleScrollHost extends StatefulWidget {
  const LargeTitleScrollHost({super.key, required this.child, this.controller});

  final Widget child;
  final LargeTitleMotionController? controller;

  @override
  State<LargeTitleScrollHost> createState() => _LargeTitleScrollHostState();
}

class _LargeTitleScrollHostState extends State<LargeTitleScrollHost> {
  LargeTitleMotionController? _owned;

  LargeTitleMotionController get _controller =>
      widget.controller ?? (_owned ??= LargeTitleMotionController());

  @override
  void dispose() {
    _owned?.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _controller.updateFromMetrics(notification.metrics);
    }
    return false;
  }

  bool _onMetrics(ScrollMetricsNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _controller.updateFromMetrics(notification.metrics);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return LargeTitleScope(
      controller: _controller,
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: _onMetrics,
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Compact title that fades in once the page scrolls up, linked to the same
/// large-title motion controller (MOTION.md 页面下拉顶部回弹（大标题页）).
/// Hidden at rest so pages never show an always-visible duplicate title.
class LargeTitleNavTitle extends StatelessWidget {
  const LargeTitleNavTitle({
    super.key,
    required this.title,
    this.style,
    this.alignment = Alignment.centerLeft,
    this.padding = EdgeInsets.zero,
    this.textAlign,
    this.maxLines = 1,
  });

  final String title;
  final TextStyle? style;
  final Alignment alignment;
  final EdgeInsetsGeometry padding;
  final TextAlign? textAlign;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final motion = LargeTitleScope.maybeOf(context);
    if (motion == null) return const SizedBox.shrink();
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: motion,
      builder: (context, _) {
        if (motion.scrollOffset <= 0) return const SizedBox.shrink();
        final progress = reduced
            ? 1.0
            : (motion.scrollOffset / LargeTitleMotionController.scrollFadeDistance).clamp(0.0, 1.0);
        return IgnorePointer(
          child: Opacity(
            opacity: progress,
            child: Padding(
              padding: padding,
              child: Align(
                alignment: alignment,
                child: Text(
                  title,
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                  textAlign: textAlign,
                  style: style,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Compact top bar used by large-title pages without a pinned header. It only
/// materializes once the page has scrolled up, fading its surface and title
/// with scroll progress.
class LargeTitleNavBar extends StatelessWidget {
  const LargeTitleNavBar({
    super.key,
    required this.title,
    required this.background,
    this.style,
    this.height = 56,
    this.padding = const EdgeInsets.symmetric(horizontal: 18),
    this.leading,
    this.trailing,
  });

  final String title;
  final Color background;
  final TextStyle? style;
  final double height;
  final EdgeInsetsGeometry padding;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final motion = LargeTitleScope.maybeOf(context);
    if (motion == null) return const SizedBox.shrink();
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: motion,
      builder: (context, _) {
        if (motion.scrollOffset <= 0) return const SizedBox.shrink();
        final progress = reduced
            ? 1.0
            : (motion.scrollOffset / LargeTitleMotionController.scrollFadeDistance).clamp(0.0, 1.0);
        return SizedBox(
          height: height,
          child: DecoratedBox(
            decoration: BoxDecoration(color: background.withValues(alpha: progress)),
            child: Padding(
              padding: padding,
              child: Row(
                children: [
                  ?leading,
                  Expanded(
                    child: Opacity(
                      opacity: progress,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style,
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Applies linear pull scale/fade to a large title. Reduced motion and zero
/// metrics leave the child untouched.
class LargeTitleTransform extends StatelessWidget {
  const LargeTitleTransform({
    super.key,
    required this.child,
    this.controller,
    this.alignment = Alignment.bottomLeft,
  });

  final Widget child;
  final LargeTitleMotionController? controller;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final motion = controller ?? LargeTitleScope.maybeOf(context);
    if (motion == null || MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedBuilder(
      animation: motion,
      child: child,
      builder: (context, inner) {
        if (motion.pull <= 0 && motion.scrollOffset <= 0) return inner!;
        return Opacity(
          opacity: motion.opacity,
          child: Transform.scale(scale: motion.scale, alignment: alignment, child: inner),
        );
      },
    );
  }
}
