// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';

/// Unified bottom content clearance so the floating tabbar / mini disc never
/// covers the last item of a list (maintainer P0 "tabbar不能挡住内容").
///
/// Geometry: in tabbar and fab states the 56dp mini disc's top edge sits
/// 87dp above the screen bottom (plus `viewPadding.bottom`). 112dp leaves a
/// 25dp breathing gap above the disc. Pages that hide the disc and tabbar
/// (settings, sources, track edit, multi-select) use 32dp + viewPadding.
const double bottomClearanceWithDisc = 112;
const double bottomClearanceWithoutDisc = 32;

// Leave the last row fully above the tab bar's 52dp feather.
const double tabFadeHeight = 140;
double tabContentInset(BuildContext context) =>
    tabFadeHeight + 10 + MediaQuery.viewPaddingOf(context).bottom;

double bottomContentInset(BuildContext context, {bool discVisible = true}) {
  final base = discVisible ? bottomClearanceWithDisc : bottomClearanceWithoutDisc;
  return base + MediaQuery.viewPaddingOf(context).bottom;
}
