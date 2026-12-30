// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';

/// Horizontal slide container for the two shell branches (MOTION.md 一级 Tab 切换).
///
/// All branch children stay mounted; inactive branches are offstage and
/// excluded from pointer, semantics and focus immediately. A new target
/// continues from the current interpolation and the latest target wins.
class TabSlideContainer extends StatefulWidget {
  const TabSlideContainer({super.key, required this.currentIndex, required this.children});

  final int currentIndex;
  final List<Widget> children;

  @override
  State<TabSlideContainer> createState() => _TabSlideContainerState();
}

class _TabSlideContainerState extends State<TabSlideContainer> with SingleTickerProviderStateMixin {
  static const Duration _fullDuration = Duration(milliseconds: 240);

  late final AnimationController _controller;
  late double _from;
  late double _target;
  late int _lastCurrent;

  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  double get _position => _from + (_target - _from) * Curves.easeOut.transform(_controller.value);

  @override
  void initState() {
    super.initState();
    _lastCurrent = widget.currentIndex;
    _from = _target = widget.currentIndex.toDouble();
    _controller = AnimationController(vsync: this, value: 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduced) _snapTo(widget.currentIndex);
  }

  @override
  void didUpdateWidget(covariant TabSlideContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex == _lastCurrent) return;
    _lastCurrent = widget.currentIndex;
    if (_reduced) {
      _snapTo(widget.currentIndex);
      return;
    }
    final current = _position;
    _from = current;
    _target = widget.currentIndex.toDouble();
    final span = (_target - current).abs().clamp(0.2, 1.0);
    _controller.duration = Duration(milliseconds: (_fullDuration.inMilliseconds * span).round());
    _controller.forward(from: 0);
  }

  void _snapTo(int index) {
    _controller.stop();
    _from = _target = index.toDouble();
    _controller.value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        return ClipRect(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final position = _position;
              return Stack(
                fit: StackFit.expand,
                children: [
                  for (var index = 0; index < widget.children.length; index++)
                    _branch(index, position, width),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _branch(int index, double position, double width) {
    final delta = index - position;
    final visible = delta.abs() < 1.0 - 1e-6;
    final active = index == widget.currentIndex;
    final opacity = active ? 1.0 : (1 - 0.12 * delta.abs()).clamp(0.88, 1.0);

    // Keep the wrapper chain identical for active and inactive branches so
    // toggling isolation never changes tree depth and never resets branch
    // state. Only the boolean properties change.
    final child = TickerMode(
      enabled: active,
      child: ExcludeFocus(
        excluding: !active,
        child: ExcludeSemantics(
          excluding: !active,
          child: IgnorePointer(
            ignoring: !active,
            child: Transform.translate(
              offset: Offset(delta * width, 0),
              child: Opacity(opacity: opacity, child: widget.children[index]),
            ),
          ),
        ),
      ),
    );
    return Positioned.fill(
      child: Offstage(offstage: !visible, child: child),
    );
  }
}
