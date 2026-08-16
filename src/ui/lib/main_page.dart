//main_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui/404page.dart';
import 'windows_setting.dart' as win;
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import 'connect.dart';

const TextStyle default_style_small = TextStyle(
  color: Colors.black,
  fontSize: 12,
  decoration: TextDecoration.none,
  fontWeight: FontWeight.normal,
  fontFamily: "MiSans",
);
const TextStyle default_style_normal = TextStyle(
  color: Colors.black,
  fontSize: 15,
  decoration: TextDecoration.none,
  fontWeight: FontWeight.normal,
  fontFamily: "MiSans",
);
const TextStyle default_style_big = TextStyle(
  color: Colors.black,
  fontSize: 25,
  decoration: TextDecoration.none,
  fontWeight: FontWeight.normal,
  fontFamily: "MiSans",
);
const TextStyle default_style_small_bold = TextStyle(
  color: Colors.black,
  fontSize: 12,
  decoration: TextDecoration.none,
  fontWeight: FontWeight.bold,
  fontFamily: "MiSans",
);
const TextStyle default_style_normal_bold = TextStyle(
  color: Colors.black,
  fontSize: 15,
  decoration: TextDecoration.none,
  fontWeight: FontWeight.bold,
  fontFamily: "MiSans",
);
const TextStyle default_style_big_bold = TextStyle(
  color: Colors.black,
  fontSize: 25,
  decoration: TextDecoration.none,
  fontWeight: FontWeight.bold,
  fontFamily: "MiSans",
);

List media_formats = [
  "wav",
  "mp3",
  "mp4",
  "m4a",
  "aac",
  "ogg",
  "flac",
  "wma",
  "amr",
  "aiff",
  "ape",
  "mid",
  "midi",
  "wmv",
  "avi",
  "mkv",
  "mov",
  "mpeg",
];
String media_file_path = "";
TextEditingController input_controler = TextEditingController();
TextEditingController result1_controler = TextEditingController();
TextEditingController result2_controler = TextEditingController();

void main() async {
  await win.init();
  runApp(MaterialApp(home: Scaffold(body: MainPage())));
}

Future<void> copyText(String text) async {
  await Clipboard.setData(ClipboardData(text: text));
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  Future<void> _autoConnect() async {
    final ok = await PythonBridge.instance.ensureConnected();
    if (!mounted) return;
    if (!ok) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => Erro_page(next_page: const MainPage()),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _autoConnect();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          _Background(),
          Center(child: MyApp()),
        ],
      ),
    );
  }
}

class _Background extends StatelessWidget {
  const _Background({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.blueGrey[50],
      padding: EdgeInsets.all(10),
      child: Container(
        padding: EdgeInsets.all(5.0),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.blueGrey[200]!, width: 3),
        ),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.blueGrey[200]!, width: 1),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: SingleChildScrollView(
        child: Container(
          constraints: BoxConstraints(maxWidth: 600),
          //height: 1000,
          margin: EdgeInsets.all(40),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.blueGrey, width: 2),
            color: Colors.white,
            boxShadow: [
              BoxShadow(color: Colors.blueGrey[200]!, offset: Offset(10, 10)),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Container(
                margin: EdgeInsets.only(top: 20),
                child: Text("ParaTranscriber", style: default_style_big_bold),
              ),
              SizedBox(height: 10,),
              _Separate(),
              Upload(),
              _Separate(),
              SizedBox(height: 20),
              ProcessPart(),
              Bottombar()
            ],
          ),
        ),
      ),
    );
  }
}

class _Separate extends StatelessWidget {
  const _Separate({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.blueGrey[400],
      width: double.infinity,
      height: 0.5,
      margin: EdgeInsets.only(left: 40, right: 40),
    );
  }
}

class Upload extends StatefulWidget {
  const Upload({super.key});

  @override
  State<Upload> createState() => _UploadState();
}

class _UploadState extends State<Upload> {
  bool is_upload = false;

  Widget reject() {
    return Container(
      margin: EdgeInsets.all(20),
      width: 200,
      decoration: BoxDecoration(
        color: const Color.fromARGB(56, 224, 247, 250),
        borderRadius: BorderRadius.all(Radius.circular(10)),
        border: Border.all(color: Colors.blueGrey[100]!, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text("请重新上传", style: default_style_small),
            Icon(Icons.block, size: 40.0),
            SizedBox(height: 10),
            Text("该文件不是媒体文件", style: default_style_small),
          ],
        ),
      ),
    );
  }

  Widget compelete() {
    String _fp = media_file_path;
    if (_fp.length > 15) {
      _fp = "..." + _fp.substring(_fp.length - 15, _fp.length);
    }
    return Container(
      margin: EdgeInsets.all(20),
      width: 200,
      decoration: BoxDecoration(
        color: const Color.fromARGB(56, 224, 247, 250),
        borderRadius: BorderRadius.all(Radius.circular(10)),
        border: Border.all(color: Colors.blueGrey[100]!, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text("上传完成！", style: default_style_small),
            Icon(Icons.add_task, size: 40.0),
            SizedBox(height: 10),
            Text("文件：$_fp", style: default_style_small),
          ],
        ),
      ),
    );
  }

  Widget release() {
    return Container(
      margin: EdgeInsets.all(20),
      //height: 100,
      width: 200,
      decoration: BoxDecoration(
        color: const Color.fromARGB(56, 224, 247, 250),
        borderRadius: BorderRadius.all(Radius.circular(10)),
        border: Border.all(color: Colors.blueGrey[100]!, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text("输入音频文件", style: default_style_small),
            Icon(Icons.arrow_circle_up, size: 40.0),
            SizedBox(height: 10),
            Text("拖动到这里上传", style: default_style_small),
          ],
        ),
      ),
    );
  }

  Widget route(int a) {
    return switch (a) {
      0 => compelete(),
      1 => release(),
      2 => reject(),
      _ => release(),
    };
  }

  int _state = 1;
  @override
  Widget build(BuildContext context) {
    return DropTarget(
      onDragDone: (details) {
        media_file_path = details.files.last.path;
        if (media_formats.contains(media_file_path?.split(".").last)) {
          _state = 0;
        } else {
          media_file_path = "";
          _state = 2;
        }
        setState(() {
          is_upload = true;
        });
      },
      child: route(_state),
    );
  }
}

class _Separate_Next extends StatelessWidget {
  const _Separate_Next({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        //Expanded(child: Container(color: Colors.blueGrey[400]!,height: 0.5,margin: EdgeInsets.only(left: 20, right: 20),),),
        Icon(Icons.arrow_drop_down_circle),
        //Expanded(child: Container(color: Colors.blueGrey[400]!,height: 0.5,margin: EdgeInsets.only(left: 20, right: 20),),),
      ],
    );
  }
}

class ProcessPart extends StatefulWidget {
  const ProcessPart({super.key});

  @override
  State<ProcessPart> createState() => _ProcessPartState();
}

class _ProcessPartState extends State<ProcessPart> {
  String tmp1 = "复制";
  String tmp2 = "复制";
  bool _processing = false;
  String _lastResult = "";
  Map<String, dynamic>? _lastPackedCache;

  void go_error_page() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => Erro_page(next_page: const MainPage()),
      ),
    );
  }

  Future<void> _startProcess() async {
    if (media_file_path.isEmpty) {
      input_controler.text = "请先拖入音频文件";
      return;
    }
    setState(() {
      _processing = true;
    });
    input_controler.text = "正在连接 Python 服务…";

    try {
      final ok = await PythonBridge.instance.ensureConnected();
      if (!mounted) return;
      if (!ok) {
        input_controler.text = "无法连接 Python 服务";
        go_error_page();
        return;
      }
      final resp = await PythonBridge.instance.processFile(media_file_path);
      if (!mounted) return;
      final taskId = resp["task_id"];
      if (taskId is! String) {
        throw Exception("服务器未返回 task_id");
      }
      await _poll(taskId);
    } catch (e) {
      input_controler.text = "错误: $e";
      go_error_page();
    } finally {
      if (mounted) {
        setState(() {
          _processing = false;
        });
      }
    }
  }

  Future<void> _poll(String taskId) async {
    while (mounted && _processing) {
      try {
        final resp = await PythonBridge.instance.getTask(taskId);
        if (!mounted) return;
        final task = resp["task"];
        if (task is! Map<String, dynamic>) break;

        final status = task["status"]?.toString() ?? "running";
        final message = task["message"]?.toString() ?? "";
        final progress = task["progress"] ?? 0;
        input_controler.text = "$progress% $message";

        if (status == "done") {
          final result = task["result"];
          if (result is Map<String, dynamic>) {
            result1_controler.text = result["result"]?.toString() ?? "";
            result2_controler.text = result["srt"]?.toString() ?? "";
            _lastResult = result1_controler.text;
            _lastPackedCache =
                result["packed_cache"] as Map<String, dynamic>?;
          }
          input_controler.text = "处理完成";
          return;
        }
        if (status == "error") {
          input_controler.text = "处理失败: ${task["error"] ?? "未知错误"}";
          return;
        }
        if (status == "stopped") {
          input_controler.text = "已停止";
          return;
        }
        await Future.delayed(const Duration(milliseconds: 500));
      } catch (e) {
        input_controler.text = "连接中断: $e";
        go_error_page();
        return;
      }
    }
  }

  Future<void> _stopProcess() async {
    try {
      await PythonBridge.instance.stopProcess();
      input_controler.text = "已发送停止请求";
    } catch (e) {
      input_controler.text = "停止失败: $e";
    }
  }

  Future<void> _continueSrt() async {
    if (_lastPackedCache == null) {
      input_controler.text = "暂无结果，请先处理音频";
      return;
    }
    try {
      input_controler.text = "正在生成 SRT…";
      final resp = await PythonBridge.instance.generateSrt(
        _lastResult,
        _lastPackedCache!,
      );
      result2_controler.text = resp["srt"]?.toString() ?? "";
      input_controler.text = "SRT 已生成";
    } catch (e) {
      input_controler.text = "SRT 生成失败: $e";
      go_error_page();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            ElevatedButton(
              child: Text("开始处理", style: default_style_normal),
              style: ButtonStyle(
                backgroundColor: WidgetStateColor.resolveWith((state) {
                  return Colors.blueGrey[50]!;
                }),
              ),
              onPressed: _processing
                  ? null
                  : () {
                      _startProcess();
                    },
            ),
            ElevatedButton(
              style: ButtonStyle(
                backgroundColor: WidgetStateColor.resolveWith((state) {
                  return Colors.blueGrey[50]!;
                }),
              ),
              child: Text("停止处理", style: default_style_normal),
              onPressed: _processing
                  ? () {
                      _stopProcess();
                    }
                  : null,
            ),
          ],
        ),

        Container(
          width: double.infinity,
          margin: EdgeInsets.only(left: 20, right: 20),
          padding: EdgeInsets.all(10),
          decoration: BoxDecoration(
            //border: Border.all(color: Colors.blueGrey[100]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                constraints: BoxConstraints(maxHeight: 100),
                child: SingleChildScrollView(
                  child: TextField(
                    style: default_style_small,
                    maxLines: null,
                    minLines: 1,
                    controller: input_controler,
                    decoration: InputDecoration(
                      label: Text("程序输出：", style: default_style_small),
                      hintText: "这里显示程序处理进度",
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        _Separate_Next(),
        Container(
          padding: EdgeInsets.only(top: 10, left: 10, right: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              ElevatedButton(
                style: ButtonStyle(
                  backgroundColor: WidgetStateColor.resolveWith((state) {
                    return Colors.blueGrey[50]!;
                  }),
                ),
                child: Text("继续生成srt", style: default_style_normal),
                onPressed: () {
                  _continueSrt();
                },
              ),
              ElevatedButton(
                style: ButtonStyle(
                  backgroundColor: WidgetStateColor.resolveWith((state) {
                    return Colors.blueGrey[50]!;
                  }),
                ),
                child: Text(tmp1, style: default_style_normal),
                onPressed: () {
                  copyText(result1_controler.text);
                  setState(() {
                    tmp1 = "OK!";
                  });
                  Future.delayed(Duration(milliseconds: 500), () {
                    setState(() {
                      tmp1 = "复制";
                    });
                  });
                },
              ),
            ],
          ),
        ),
        Container(
          margin: EdgeInsets.only(left: 20, right: 20),
          padding: EdgeInsets.all(10),
          constraints: BoxConstraints(maxHeight: 200),
          width: double.infinity,
          //decoration: BoxDecoration(border: Border.all(color: Colors.black)),
          child: SingleChildScrollView(
            child: TextField(
              readOnly: true,
              style: default_style_small,
              maxLines: null,
              minLines: 1,
              controller: result1_controler,
              decoration: InputDecoration(
                label: Text("识别结果：", style: default_style_small),
                hintText: "结果会显示在这里",
              ),
            ),
          ),
        ),
        _Separate_Next(),
        Container(
          width: double.infinity,
          margin: EdgeInsets.only(left: 20, right: 20),
          padding: EdgeInsets.all(10),
          decoration: BoxDecoration(
            //border: Border.all(color: Colors.blueGrey[200]!, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                constraints: BoxConstraints(maxHeight: 400),
                child: SingleChildScrollView(
                  child: TextField(
                    style: default_style_small,
                    maxLines: null,
                    minLines: 1,
                    controller: result2_controler,
                    decoration: InputDecoration(
                      label: Text("SRT: ", style: default_style_small),
                      hintText: "SRT生成结果会显示在这里",
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 10,),
        Container(
          padding: EdgeInsets.only(left: 10, right: 10, bottom: 30),
          child: 
              ElevatedButton(
                style: ButtonStyle(
                  backgroundColor: WidgetStateColor.resolveWith((state) {
                    return Colors.blueGrey[50]!;
                  }),
                ),
                child: Text(tmp2, style: default_style_normal),
                onPressed: () {
                  copyText(result2_controler.text);
                  setState(() {
                    tmp2 = "OK!";
                  });
                  Future.delayed(Duration(milliseconds: 500), () {
                    setState(() {
                      tmp2 = "复制";
                    });
                  });
                },
              ),
            
          ),
      ],
    );
  }
}

class Bottombar extends StatelessWidget {
  const Bottombar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      child: Column(
        children: [
          _Separate(),
          Container(
            padding: EdgeInsets.all(10),
            child: GestureDetector(
              onTap: () async {
                Uri url = Uri.https("github.com","/TemautXBXBSAA");
                if (await canLaunchUrl(url)){
                  await launchUrl(url);
                } else{
                  return;
                }
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  SvgPicture.asset("asset/svg/github.svg"),
                  Text("By TemautXBXBSAA",style: default_style_small,)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}