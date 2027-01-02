// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/startup/startup_controller.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_message_overlay.dart';
import 'package:minusic/shared/feedback/undo_controller.dart';
import 'package:minusic/shared/playback/queue_launcher.dart';
import 'package:minusic/ui/scroll_behavior.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:minusic/shared/widgets/track_tile.dart';
import 'package:minusic/features/player/data/playback_providers.dart';
import 'package:minusic/features/player/data/media_mute.dart';
import 'package:minusic/features/player/ui/lock_player.dart';
import 'package:minusic/features/player/ui/player_providers.dart';

/// Resolves supported app locales: any zh (incl. zh-TW/HK/MO) maps to
/// Simplified Chinese (no Traditional option, 2026-12-29 定版), en maps to
/// English, unsupported language falls back to English (default remains system).
Locale resolveAppLocale(Locale? locale, Iterable<Locale> supportedLocales) {
  if (locale != null && locale.languageCode == 'zh') return const Locale('zh');
  if (locale != null && locale.languageCode == 'en') return const Locale('en');
  // Maintainer decision (2026-12-30): unknown system language falls back to
  // English (app default remains LanguageChoice.system, not forced English).
  return const Locale('en');
}

class MinusicApp extends ConsumerStatefulWidget {
  const MinusicApp({super.key, this.localeOverride});

  /// Test hook to pin app locale deterministically.
  final Locale? localeOverride;

  @override
  ConsumerState<MinusicApp> createState() => _MinusicAppState();
}

class _MinusicAppState extends ConsumerState<MinusicApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(startupControllerProvider.notifier).initialize();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(startupControllerProvider.notifier).refreshAfterResume();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(mediaMuteProvider);
    final failedTracks = ref.watch(failedTracksProvider);
    final failedTrackRecords = ref.watch(failedTrackRecordsProvider);
    final router = ref.watch(appRouterProvider);
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final language = settings.language;
    AppHaptics.level = settings.hapticLevel;
    final accent = Color(settings.accentColorValue);
    final material = switch (settings.material) {
      ThemeMaterialChoice.standard => AppMaterial.standard,
      ThemeMaterialChoice.neumorphic => AppMaterial.neumorphic,
      ThemeMaterialChoice.glass => AppMaterial.glass,
    };
    return MaterialApp.router(
      // 跟随系统时 locale 为 null，系统语言不受支持时回退 supportedLocales
      // 回退到英文（首项或 localeResolutionCallback 返回 en）。
      locale:
          widget.localeOverride ??
          switch (language) {
            LanguageChoice.system => null,
            LanguageChoice.simplifiedChinese => const Locale('zh'),
            LanguageChoice.english => const Locale('en'),
          },
      title: 'minusic',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(
        brightness: Brightness.light,
        accent: accent,
        palette: settings.accentPalette,
        material: material,
      ),
      darkTheme: AppTheme.build(
        brightness: Brightness.dark,
        accent: accent,
        palette: settings.accentPalette,
        material: material,
      ),
      themeMode: switch (settings.themeMode) {
        ThemeModeChoice.light => ThemeMode.light,
        ThemeModeChoice.dark => ThemeMode.dark,
        ThemeModeChoice.system => ThemeMode.system,
      },
      routerConfig: router,
      scrollBehavior: const AppScrollBehavior(),
      localeResolutionCallback: resolveAppLocale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        final style = Theme.of(context).extension<AppMaterialStyle>();
        final gradient = style?.pageGradient;
        final media = MediaQuery.of(context);
        final content = AnnotatedRegion<SystemUiOverlayStyle>(
          key: const Key('app-status-bar-style'),
          value: statusBarStyleForBackground(gradient?.first ?? appColorsOf(context).background),
          child: MediaQuery(
            data: media.copyWith(
              disableAnimations:
                  media.disableAnimations || settings.motionLevel == MotionLevel.reduced,
            ),
            child: FailedTrackScope(
              notifier: failedTracks,
              child: TrackFailureDetailsScope(
                notifier: failedTrackRecords,
                child: LockPlayerHost(
                  child: Stack(
                    children: [
                      child ?? const SizedBox.shrink(),
                      const _PlaybackNoticeHost(),
                      const AppMessageOverlay(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        if (gradient != null) {
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: gradient,
              ),
            ),
            child: content,
          );
        }
        return content;
      },
    );
  }
}

class _PlaybackNoticeHost extends ConsumerWidget {
  const _PlaybackNoticeHost();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(playbackSnapshotProvider, (previous, next) {
      final snapshot = next.value;
      if (snapshot == null ||
          snapshot.notice == null ||
          snapshot.noticeSerial == previous?.value?.noticeSerial) {
        return;
      }
      final l10n = AppLocalizations.of(context);
      if (l10n == null) return;
      if (snapshot.notice == 'manual_track_unplayable_stopped') {
        ref
            .read(undoControllerProvider.notifier)
            .push(
              UndoAction(
                message: playbackErrorMessage(l10n, snapshot.error),
                tone: UndoTone.info,
                viewLabel: l10n.retry,
                onView: () => ref.read(playerUiControllerProvider.notifier).retry(),
              ),
            );
        return;
      }
      final notice = switch (snapshot.notice) {
        'skipped_single' => (
          l10n.skippedUnplayableSingle(snapshot.noticeTrackTitle ?? ''),
          UndoTone.info,
        ),
        'skipped_multiple' => (l10n.skippedUnplayableMultiple(snapshot.noticeCount), UndoTone.info),
        'manual_track_unplayable_paused' => (l10n.manualTrackUnplayablePaused, UndoTone.info),
        'queue_all_unplayable' => (l10n.queueAllUnplayable, UndoTone.warning),
        'loop_one_failed_stopped' => (l10n.loopOneFailedStopped, UndoTone.warning),
        'natural_track_unplayable_stopped' => (
          l10n.naturalTrackUnplayableStopped,
          UndoTone.warning,
        ),
        _ => null,
      };
      if (notice == null) return;
      ref.read(undoControllerProvider.notifier).pushMessage(notice.$1, tone: notice.$2);
    });
    return const SizedBox.shrink();
  }
}
