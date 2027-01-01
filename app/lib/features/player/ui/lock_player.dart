import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/ui/player_page.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';

const lockPlayerChannel = MethodChannel('minusic/lock_player');

final _enabledProvider = Provider<bool>(
  (ref) =>
      ref.watch(appSettingsProvider.select((s) => s.value?.lockScreenPlayer == true)) &&
      ref.watch(playbackSnapshotProvider.select((s) => s.value?.currentTrackId != null)),
);

class LockPlayerHost extends ConsumerStatefulWidget {
  const LockPlayerHost({required this.child, super.key});
  final Widget child;
  @override
  ConsumerState<LockPlayerHost> createState() => _LockPlayerHostState();
}

class _LockPlayerHostState extends ConsumerState<LockPlayerHost> {
  int? _generation;
  Future<void> _send(String method, Object value) async {
    try {
      await lockPlayerChannel.invokeMethod<void>(method, value);
    } on MissingPluginException {
      // Android activity is not attached.
    } on PlatformException {
      // Unsupported keyguard implementation.
    }
  }

  @override
  void initState() {
    super.initState();
    lockPlayerChannel.setMethodCallHandler((call) async {
      if (!mounted) return;
      switch (call.method) {
        case 'attached':
          await _send('enable', ref.read(_enabledProvider));
          if (mounted && _generation != null) setState(() => _generation = null);
        case 'locked':
          final token = call.arguments as int;
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() => _generation = token);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _generation == token) unawaited(_send('ready', token));
          });
        case 'unlocked':
          setState(() => _generation = null);
      }
    });
    ref.listenManual(
      _enabledProvider,
      (_, enabled) => unawaited(_send('enable', enabled)),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    lockPlayerChannel.setMethodCallHandler(null);
    unawaited(_send('enable', false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locked = _generation != null;
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: locked,
          child: ExcludeFocus(
            excluding: locked,
            child: TickerMode(enabled: !locked, child: widget.child),
          ),
        ),
        if (locked)
          Overlay(initialEntries: [OverlayEntry(builder: (_) => const PlayerPage(locked: true))]),
      ],
    );
  }
}
