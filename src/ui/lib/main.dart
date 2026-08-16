import 'package:flutter/material.dart';
import 'start_page.dart' as start;
import 'download_page.dart' as download;
import 'windows_setting.dart' as win;
import 'main_page.dart' as main_page;
import '404page.dart' as e;
import 'connect.dart';
import 'ui_config.dart';

void main() async {
  await win.init();
  final config = await UiConfig.load();
  runApp(MyApp(firstRun: config.isFirstRun));
}

class MyApp extends StatefulWidget {
  final bool firstRun;
  const MyApp({super.key, this.firstRun = true});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      PythonBridge.instance.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: widget.firstRun
          ? start.StartPage(
              next_page: download.DownloadPage(
                next_page: main_page.MainPage(),
              ),
            )
          : main_page.MainPage(),
    );
  }
}

Widget erro(){
  return e.Erro_page();
}