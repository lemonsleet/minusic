import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/player/data/playback_bootstrap.dart';

void main() {
  test('background audio initializes before runApp', () async {
    final events = <String>[];

    await runWithPlaybackBackground(
      app: const SizedBox(),
      initializeBackground: () async {
        events.add('audio');
      },
      runApplication: (_) {
        events.add('runApp');
      },
    );

    expect(events, ['audio', 'runApp']);
  });
}
