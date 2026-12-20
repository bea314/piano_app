import 'dart:io' show Platform;

import 'package:flutter/services.dart';

bool get pianoIsMobile => Platform.isIOS || Platform.isAndroid;

Future<void> configurePianoSystemChrome() async {
  if (!pianoIsMobile) return;
  // Allow portrait and landscape so the in-app portrait-rotation toggle can
  // present a sideways keyboard on phones held upright.
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
}

Future<void> resetPianoSystemChrome() async {
  if (!pianoIsMobile) return;
  await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
}
