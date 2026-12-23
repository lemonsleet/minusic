import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/l10n/app_localizations.dart';

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [GoRoute(path: '/', builder: (context, state) => const BootstrapPage())],
  );
}

class BootstrapPage extends StatelessWidget {
  const BootstrapPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appName)),
      body: Center(child: Text(l10n.appReady)),
    );
  }
}
