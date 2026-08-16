import 'dart:io';
import 'package:window_manager/window_manager.dart';
import 'package:flutter/material.dart';

const min_size = Size(410, 833);


Future<void> init() async {
  if ((Platform.isWindows || Platform.isMacOS) == false) {
    return;
  }
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();
  WindowOptions opt = WindowOptions(size: min_size,
  minimumSize: min_size,
  title: "ParaTranscriber",
  );
  await windowManager.waitUntilReadyToShow(opt, () {});
}
