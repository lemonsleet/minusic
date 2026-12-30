// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';

/// Global vertical scroll behavior: rubber-band overscroll with the
/// stretching indicator, and no bounce/scale under reduced motion.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const ClampingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
    }
    return const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  }

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return super.buildOverscrollIndicator(context, child, details);
    }
    return StretchingOverscrollIndicator(axisDirection: details.direction, child: child);
  }
}

/// Clamping behavior for exempt regions (reorder lists, sheets, pinned
/// detail headers, horizontal filter/range bars).
class AppClampingScrollBehavior extends MaterialScrollBehavior {
  const AppClampingScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
}
