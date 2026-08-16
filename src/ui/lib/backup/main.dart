import 'package:flutter/material.dart';
import 'start_page.dart' as start;
import 'download_page.dart' as download;
import 'windows_setting.dart' as win;
import 'main_page.dart' as main_page;
import '404page.dart' as e;

void main() async {
  await win.init();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: start.StartPage(
        next_page: download.DownloadPage(
          next_page: main_page.MainPage(),
          )
      ),
    );
  }
}

Widget erro(){
  return e.Erro_page();
}