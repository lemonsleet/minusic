// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/shared/overlay/overlay_providers.dart';
import 'package:minusic/shared/overlay/toast_widgets.dart';

class AppOverlayHost extends ConsumerStatefulWidget {
  const AppOverlayHost({
    super.key,
    required this.child,
    this.location,
    this.routeListenable,
    this.locationReader,
  });

  final Widget child;
  final String? location;
  final Listenable? routeListenable;
  final String Function()? locationReader;

  @override
  ConsumerState<AppOverlayHost> createState() => _AppOverlayHostState();
}

class _AppOverlayHostState extends ConsumerState<AppOverlayHost> with WidgetsBindingObserver {
  String? _lastPath;

  @override
  void initState() {
    super.initState();
    _lastPath = widget.locationReader?.call() ?? widget.location;
    widget.routeListenable?.addListener(_onRouteChanged);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final notifier = ref.read(messageToastProvider.notifier);
    if (state == AppLifecycleState.resumed) {
      notifier.resumeFromLifecycle();
    } else {
      notifier.pauseForLifecycle();
    }
  }

  void _onRouteChanged() {
    if (!mounted) return;
    final nextPath = widget.locationReader?.call() ?? widget.location;
    if (nextPath != _lastPath) {
      _lastPath = nextPath;
      ref.read(messageToastProvider.notifier).clear();
    }
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant AppOverlayHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.routeListenable != widget.routeListenable) {
      oldWidget.routeListenable?.removeListener(_onRouteChanged);
      widget.routeListenable?.addListener(_onRouteChanged);
    }
  }

  @override
  void dispose() {
    widget.routeListenable?.removeListener(_onRouteChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alert = ref.watch(importantAlertProvider);
    final message = ref.watch(messageToastProvider);
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final viewPaddingBottom = MediaQuery.viewPaddingOf(context).bottom;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final effectiveLocation = widget.locationReader != null
        ? widget.locationReader!()
        : (widget.location ?? '');
    final baseBottom = isSettingsLocation(effectiveLocation) ? 32.0 : 124.0;
    final bottomOffset = computeMessageBottom(
      baseBottom: baseBottom,
      viewPaddingBottom: viewPaddingBottom,
      viewInsetsBottom: viewInsetsBottom,
    );

    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (alert != null)
          Positioned(
            top: topInset + 8,
            left: 16,
            right: 16,
            child: Align(
              alignment: Alignment.topCenter,
              child: _EntryAnimation(
                key: ValueKey('alert-entry-${alert.serial}'),
                reduced: reduced,
                fromBottom: false,
                child: ImportantAlertCard(
                  data: alert,
                  onDismiss: () => ref.read(importantAlertProvider.notifier).dismiss(),
                  onAction: () async {
                    final action = alert.onAction;
                    if (action != null) await action();
                    if (!alert.keepOpenOnAction && mounted) {
                      ref.read(importantAlertProvider.notifier).dismiss();
                    }
                  },
                ),
              ),
            ),
          ),
        if (message != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: AnimatedPadding(
              duration: reduced ? Duration.zero : const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              padding: EdgeInsets.only(bottom: bottomOffset),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: screenWidth - 32 > 360 ? 360 : screenWidth - 32,
                  ),
                  child: MouseRegion(
                    onEnter: (_) => ref.read(messageToastProvider.notifier).pause(),
                    onExit: (_) => ref.read(messageToastProvider.notifier).resume(),
                    child: Listener(
                      onPointerDown: (_) => ref.read(messageToastProvider.notifier).pause(),
                      onPointerUp: (_) => ref.read(messageToastProvider.notifier).resume(),
                      onPointerCancel: (_) => ref.read(messageToastProvider.notifier).resume(),
                      child: _EntryAnimation(
                        key: ValueKey('msg-entry-${message.serial}'),
                        reduced: reduced,
                        fromBottom: true,
                        child: MessageToastCard(
                          data: message,
                          onDismiss: () => ref.read(messageToastProvider.notifier).clear(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _EntryAnimation extends StatelessWidget {
  const _EntryAnimation({
    super.key,
    required this.reduced,
    required this.fromBottom,
    required this.child,
  });

  final bool reduced;
  final bool fromBottom;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: reduced ? 100 : 180),
      curve: reduced ? Curves.linear : const Cubic(0.23, 1, 0.32, 1),
      builder: (context, t, inner) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, reduced ? 0 : (fromBottom ? 8 : -8) * (1 - t)),
          child: inner,
        ),
      ),
      child: child,
    );
  }
}
