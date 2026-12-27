// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/di/providers.dart';
import 'package:minusic/core/startup/startup_controller.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/settings/data/app_settings_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/overlay/app_overlay_host.dart';

/// Resolves supported app locales: zh-TW/HK/MO or explicit Hant map to zh_Hant,
/// other zh map to Simplified, en maps to English, unsupported fallback to zh.
Locale resolveAppLocale(Locale? locale, Iterable<Locale> supportedLocales) {
  if (locale != null && locale.languageCode == 'zh') {
    final hant =
        locale.scriptCode == 'Hant' || const {'TW', 'HK', 'MO'}.contains(locale.countryCode);
    return hant
        ? const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')
        : const Locale('zh');
  }
  if (locale != null && locale.languageCode == 'en') return const Locale('en');
  return const Locale('zh');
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
    final router = ref.watch(appRouterProvider);
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final language = settings.language;
    final accent = Color(settings.accentColorValue);
    final material = switch (settings.material) {
      ThemeMaterialChoice.standard => AppMaterial.standard,
      ThemeMaterialChoice.neumorphic => AppMaterial.neumorphic,
      ThemeMaterialChoice.glass => AppMaterial.glass,
    };
    return MaterialApp.router(
      // 跟随系统时 locale 为 null，系统语言不受支持时回退 supportedLocales
      // 首项简体中文 (docs/design DESIGN.md 多语言)。
      locale:
          widget.localeOverride ??
          switch (language) {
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
      theme: AppTheme.build(brightness: Brightness.light, accent: accent, material: material),
      darkTheme: AppTheme.build(brightness: Brightness.dark, accent: accent, material: material),
      themeMode: switch (settings.themeMode) {
        ThemeModeChoice.light => ThemeMode.light,
        ThemeModeChoice.dark => ThemeMode.dark,
        ThemeModeChoice.system => ThemeMode.system,
      },
      routerConfig: router,
      localeResolutionCallback: resolveAppLocale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        final style = Theme.of(context).extension<AppMaterialStyle>();
        final gradient = style?.pageGradient;
        Widget body = child ?? const SizedBox.shrink();
        if (gradient != null && child != null) {
          body = DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: gradient,
              ),
            ),
            child: child,
          );
        }
        return AppOverlayHost(
          routeListenable: router.routerDelegate,
          locationReader: () => router.routeInformationProvider.value.uri.path,
          child: body,
        );
      },
    );
  }
}
