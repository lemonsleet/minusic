import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/app.dart';
import 'package:minusic/features/player/data/playback_bootstrap.dart';

Future<void> main() async {
  await runWithPlaybackBackground(app: const ProviderScope(child: MinusicApp()));
}
