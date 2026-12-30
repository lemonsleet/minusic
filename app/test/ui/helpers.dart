// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/ui/ui.dart';

/// Wraps a widget in a MaterialApp with the project's [AppTheme] so UI
/// library components resolve semantic tokens correctly.
Widget wrapWithTheme(Widget child, {bool dark = false}) {
  return MaterialApp(
    theme: AppTheme.build(brightness: dark ? Brightness.dark : Brightness.light),
    home: Scaffold(body: Center(child: child)),
  );
}

/// Wraps with reduced-motion enabled (disableAnimations).
Widget wrapReducedMotion(Widget child) {
  return MediaQuery(
    data: const MediaQueryData(disableAnimations: true),
    child: wrapWithTheme(child),
  );
}

/// Finds a [MinusicIcon] by its icon data name.
Finder findMinusicIcon(String name) {
  return find.byWidgetPredicate((widget) => widget is MinusicIcon && widget.icon.name == name);
}

/// Returns the [MinusicIcon] widget's painter color for theme assertions.
Color? iconColorOf(WidgetTester tester, String name) {
  final widget = tester.widget<MinusicIcon>(findMinusicIcon(name));
  return widget.color;
}
