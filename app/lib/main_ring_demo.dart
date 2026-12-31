// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/features/player/ui/debug/holographic_ring_demo_page.dart';

/// Standalone entry point for the HolographicChargingRing Demo.
/// Build/run with:
/// `flutter run -t lib/main_ring_demo.dart --android-project-arg=ringDemoApplicationIdSuffix=ringdemo`
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: HolographicDemoApp()));
}
