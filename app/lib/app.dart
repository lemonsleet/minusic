// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/startup/startup_controller.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';

class MinusicApp extends ConsumerStatefulWidget {
  const MinusicApp({super.key});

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
    final router = ref.watch(appRouterProvider);
    final language = ref.watch(appSettingsProvider).value?.language ?? LanguageChoice.system;
    return MaterialApp.router(
      // 跟随系统时 locale 为 null，系统语言不受支持时回退 supportedLocales
      // 首项简体中文 (docs/design DESIGN.md 多语言)。
      locale: switch (language) {
        LanguageChoice.system => null,
        LanguageChoice.simplifiedChinese => const Locale('zh'),
        LanguageChoice.english => const Locale('en'),
        LanguageChoice.traditionalChinese => const Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
        ),
      },
      title: 'minusic',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
