import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/app.dart';
import 'package:minusic/core/database/app_database.dart';
import 'package:minusic/core/startup/database_downgrade_app.dart';
import 'package:minusic/features/player/data/playback_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Probe the database before building the app so a downgrade (older app,
  // newer database) becomes a clear prompt instead of a crash inside the
  // first provider that touches the library. The probe connection is
  // closed again; the app opens its own through appDatabaseProvider.
  final probe = AppDatabase();
  try {
    await probe.ensureOpen();
  } on DatabaseDowngradeException catch (error) {
    await probe.close();
    runApp(ProviderScope(child: DatabaseDowngradeApp(error: error)));
    return;
  }
  await probe.close();
  await runWithPlaybackBackground(app: const ProviderScope(child: MinusicApp()));
}
