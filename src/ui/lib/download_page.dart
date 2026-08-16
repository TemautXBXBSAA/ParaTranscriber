// download_page.dart
import 'package:flutter/material.dart';
import 'windows_setting.dart' as win;
import 'Animation.dart' as anim;
import 'connect.dart';
import '404page.dart';
import 'ui_config.dart';

const double inf = 999999999.0;
const double pi = 3.1415;
const TextStyle default_style = TextStyle(
  color: Colors.black,
  fontSize: 20,
  decoration: TextDecoration.none,
  fontWeight: FontWeight.normal,
  fontFamily: "MiSans",
);

Map<String, String> paraformer_list = {
  // name:discription
  "iic/speech_paraformer-large-vad-punc_asr_nat-zh-cn-16k-common-vocab8404-onnx":
      "(推荐) 本模型为Paraformer-large长音频语音识别模型，采用非自回归架构，在多个中文公开数据集上取得SOTA效果。模型格式为ONNX。\n语言支持：\n - 主要支持：简体中文\n - 次要支持：英文（效果不如中文）\n核心功能：\n - 时间戳标注：提供字符级时间戳\n - 长音频处理：可直接处理数小时时长的音频文件\n限制说明：\n - 不支持实时流式识别\n - 不支持自定义热词或关键词增强\n - 不支持多说话人分离\n技术特点：\n - 采样率：16kHz\n - 词表大小：8404",
  "manyeyes/paraformer-large-zh-en-timestamp-int8-onnx-offline":
      "(推荐) 本模型为Paraformer-large长音频语音识别模型，采用非自回归架构，在多个中文公开数据集上取得SOTA效果。模型格式为ONNX。\n语言支持：\n - 主要支持：简体中文、英文\n核心功能：\n - 时间戳标注：提供字符级时间戳\n - 长音频处理：可直接处理数小时时长的音频文件\n限制说明：\n - 不支持实时流式识别\n - 不支持自定义热词或关键词增强\n - 不支持多说话人分离\n技术特点：\n - 采样率：16kHz\n - 词表大小：8404",
  "crazyant/speech_paraformer_asr_nat-zh-cn-16k-common-vocab8358-onnx":
      "本模型为Paraformer-large语音识别模型，采用非自回归架构，在多个中文公开数据集上取得SOTA效果。模型格式为ONNX。\n语言支持：\n - 主要支持：简体中文\n核心功能：\n - 语言识别：识别语音文字\n - 大小相对较小：约150MB\n限制说明：\n - 不支持实时流式识别\n - 不支持自定义热词或关键词增强\n - 长音频处理\n - 不支持多说话人分离\n技术特点：\n - 采样率：16kHz\n - 词表大小：8404",
};

Map<String, String> punctuation_list = {
  "iic/punc_ct-transformer_zh-cn-common-vocab272727-onnx":
      "本模型为Controllable Time-delay Transformer（CT-Transformer）标点预测模型，用于中文文本的标点恢复。模型格式为：ONNX。\n语言：简体中文。\n功能：\n - 标点预测：对输入文本进行标点符号预测，提升文本可读性\n - 可控时延：在保持性能 的同时有效控制标点输出的延迟，避免结果长时间不固定\n - 灵活组合：可与ASR、VAD等模型自由组合，支持语音识别后处理或纯文本输入\n注意，本模型不支持：\n - 语音识别（需配合ASR模型使用）\n - 说话人分离\n - 情感或事件识别",
  "ranger810/sherpa-onnx-punct-ct-transformer-zh-en-vocab272727-2024-04-12-int8":
      "(推荐) 本模型为 iic/punc_ct-transformer_zh-cn-common-vocab272727-pytorch 的 ONNX int8 量化版本。\n用于中文文本的标点恢复。模型格式为：ONNX。\n优点：\n - 大小极小(~70MB)。\n语言：简体中文。\n功能：\n - 标点预测：对输入文本进行标点符号预测，提升文本可读性\n - 可控时延：在保持性能 的同时有效控制标点输出的延迟，避免结果长时间不固定\n - 灵活组合：可与ASR、VAD等模型自由组合，支持语音识别后处理或纯文本输入\n注意，本模型不支持：\n - 语音识别（需配合ASR模型使用）\n - 说话人分离\n - 情感或事件识别",
};
Map<String, String> vad_list = {
  "iic/speech_fsmn_vad_zh-cn-16k-common-onnx":
      "(推荐) 本模型为FSMN-Monophone VAD模型，为语音端点检测（VAD）模型，用于检测长语音片段中有效语音的起止时间点。模型格式为：ONNX。\n\n语言：简体中文\n\n功能：\n - 语音活动检测：检测输入音频中有效语音的起止时间点信息\n - 工业级应 用：基于20,000小时工业中文任务数据训练\n - 低时延：FSMN结构支持上下文信息建模，时延可控\n - 与ASR组合：可与FunASR框架中的ASR、标点恢复等组件自由组合使用\n\n注意，本模型不支持：\n - 直接进行语音识别（仅做语音段切分）\n - 多语言混合检测（主要针对中文优化）'",
};

List<DropdownMenuEntry> para_list = gen_list_item(paraformer_list);
List<DropdownMenuEntry> punc_list = gen_list_item(punctuation_list);
List<DropdownMenuEntry> vad_list2 = gen_list_item(vad_list);

List<String> Choosed_model = ["", "", ""];

void main() async {
  await win.init();
  runApp(MaterialApp(home: DownloadPage(next_page: Debug_widget())));
}

class DownloadPage extends StatefulWidget {
  Widget? next_page;
  DownloadPage({super.key, this.next_page});
  @override
  State<DownloadPage> createState() => _DownloadPageState();
}

class _DownloadPageState extends State<DownloadPage> {
  String description = "";

  void change_description(String description) {
    setState(() {
      this.description = description;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: Colors.grey[50],
        child: Stack(
          children: [
            _Background(),
            Center(
              child: Container(
                constraints: BoxConstraints(maxWidth: 500),
                margin: EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.all(Radius.circular(20)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey,
                      spreadRadius: 1.0,
                      blurRadius: 5.0,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,

                  children: [
                    Expanded(
                      child: Container(
                        padding: EdgeInsets.all(20),
                        child: Container(
                          decoration: BoxDecoration(
                            //border: Border.all(color: Colors.black),
                          ),
                          child: ChooseP(
                            change_description: change_description,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      height: 200,
                      margin: EdgeInsets.symmetric(
                        vertical: 20,
                        horizontal: 30,
                      ),
                      padding: EdgeInsets.all(10),
                      alignment: Alignment.topLeft,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.all(Radius.circular(10)),
                        color: Colors.white,
                        border: Border.all(color: Colors.black54),
                      ),
                      child: ListView(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              "模型介绍：",
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                fontFamily: "MiSans",
                              ),
                            ),
                          ),
                          Text(description,style: TextStyle(
                            fontSize: 13,
                            fontFamily: "MiSans",
                          ),),
                        ],
                      ),
                    ),
                    Container(
                      alignment: Alignment.topCenter,
                      height: 80,
                      child: Next_Buttom(next_page: widget.next_page),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChooseP extends StatefulWidget {
  final Function change_description;
  const ChooseP({super.key, required this.change_description});

  @override
  State<ChooseP> createState() => _ChoosePState();
}

class _ChoosePState extends State<ChooseP> {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        Container(
          width: double.infinity,
          alignment: Alignment.center,
          child: Padding(
            padding: EdgeInsetsGeometry.all(10),
            child: Text("首次运行，请选择模型下载", style: default_style),
          ),
        ),
        DropdownMenu(
          width: 300,
          leadingIcon: Icon(Icons.arrow_circle_down),
          label: Text("请选择Paraformer模型."),
          dropdownMenuEntries: para_list,
          onSelected: (value) {
            setState(() {
              widget.change_description(paraformer_list[value]!);
              Choosed_model[0] = value;
            });
          },
        ),
        DropdownMenu(
          width: 300,
          leadingIcon: Icon(Icons.arrow_circle_down),
          label: Text("请选择Punctuation模型."),
          dropdownMenuEntries: punc_list,
          onSelected: (value) {
            setState(() {
              widget.change_description(punctuation_list[value]);
              Choosed_model[1] = value;
            });
          },
        ),
        DropdownMenu(
          width: 300,
          leadingIcon: Icon(Icons.arrow_circle_down),
          label: Text("请选择VAD模型."),
          dropdownMenuEntries: vad_list2,
          onSelected: (value) {
            setState(() {
              widget.change_description(vad_list[value]);
              Choosed_model[2] = value;
            });
          },
        ),
      ],
    );
  }
}

class Next_Buttom extends StatelessWidget {
  Widget? next_page;
  Next_Buttom({super.key, this.next_page});

  @override
  Widget build(BuildContext context) {
    Size screen = MediaQuery.of(context).size;
    return TextButton(
      onPressed: () {
        if (Choosed_model[0] == "" ||
            Choosed_model[1] == "" ||
            Choosed_model[2] == "") {
          return;
        }
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => Downloading(next_page: next_page),
          ),
        );
      },
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 10, horizontal: 40),
        child: Text(
          "下一步",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w400,
            color: Colors.black87,
            fontFamily: "MiSans",
          ),
        ),
      ),
    );
  }
}

class _Background extends StatelessWidget {
  const _Background({super.key});

  @override
  Widget build(BuildContext context) {
    Size screen = MediaQuery.of(context).size;

    return Stack(
      children: [
        Positioned(
          top: screen.height * 1 / 6,
          child: Container(
            width: inf,
            height: inf,
            transform: Matrix4.rotationZ(deg2rad(10)),
            decoration: BoxDecoration(color: Colors.blueGrey[50]),
          ),
        ),
        Positioned(
          top: screen.height * 10 / 19,
          left: -screen.width * 1 / 2,
          child: Container(
            width: inf,
            height: inf,
            transform: Matrix4.rotationZ(deg2rad(-10)),
            decoration: BoxDecoration(color: Colors.blueGrey[100]),
          ),
        ),
        Positioned(
          top: screen.height * 2 / 3,
          left: -screen.width * 1 / 2,
          child: Container(
            width: inf,
            height: inf,
            transform: Matrix4.rotationZ(deg2rad(5)),
            decoration: BoxDecoration(color: Colors.blueGrey[200]),
          ),
        ),
      ],
    );
  }
}

double deg2rad(double deg) {
  return deg * (pi / 180);
}

double rad2deg(double rad) {
  return rad * (180 / pi);
}

List<DropdownMenuEntry> gen_list_item(Map<String, dynamic> items) {
  List<DropdownMenuEntry<String>> list = [];

  for (var item in items.keys) {
    list.add(DropdownMenuEntry(value: item, label: item));
  }
  return list;
}

class Downloading extends StatefulWidget {
  Widget? next_page;
  Downloading({super.key, this.next_page});
  @override
  State<Downloading> createState() => _DownloadingState();
}

class _DownloadingState extends State<Downloading> {
  String description = "请先选择一个模型";
  bool ignore_button = true;
  String tmp = "下载中……";
  double? value_ = null;
  String? error_text;

  void release_button() {
    setState(() {
      ignore_button = false;
      tmp = "下载完成";
      value_ = 1.0;
    });
  }

  void go_error_page() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => Erro_page(
          next_page: Downloading(next_page: widget.next_page),
        ),
      ),
    );
  }

  Future<void> _start() async {
    tmp = "正在启动 Python 服务…";
    final ok = await PythonBridge.instance.ensureConnected();
    if (!mounted) return;
    if (!ok) {
      setState(() {
        error_text = PythonBridge.instance.lastError ?? "无法连接服务器";
      });
      go_error_page();
      return;
    }

    try {
      final resp = await PythonBridge.instance.downloadModels({
        "paraformer": Choosed_model[0],
        "punctuation": Choosed_model[1],
        "vad": Choosed_model[2],
      });
      if (!mounted) return;
      final taskId = resp["task_id"];
      if (taskId is! String) {
        throw Exception("服务器未返回 task_id");
      }
      await _poll(taskId);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        tmp = "连接/下载出错";
        error_text = e.toString();
      });
    }
  }

  Future<void> _poll(String taskId) async {
    while (mounted) {
      try {
        final resp = await PythonBridge.instance.getTask(taskId);
        if (!mounted) return;
        final task = resp["task"];
        if (task is! Map<String, dynamic>) break;

        final status = task["status"]?.toString() ?? "running";
        final progress = (task["progress"] as num?)?.toDouble();
        final message = task["message"]?.toString() ?? "";
        setState(() {
          value_ = progress != null ? progress / 100.0 : null;
          tmp = message.isNotEmpty ? message : "下载中……";
          error_text = status == "error"
              ? (task["error"]?.toString() ?? "下载失败")
              : null;
        });

        if (status == "done") {
          try {
            await UiConfig.saveModels({
              "paraformer": Choosed_model[0],
              "punctuation": Choosed_model[1],
              "vad": Choosed_model[2],
            });
          } catch (_) {
            // 配置写入失败不应阻断首次运行流程
          }
          if (!mounted) return;
          release_button();
          return;
        }
        if (status == "error" || status == "stopped") {
          return;
        }
        await Future.delayed(const Duration(milliseconds: 500));
      } catch (e) {
        if (!mounted) return;
        setState(() {
          tmp = "连接中断";
          error_text = e.toString();
        });
        go_error_page();
        return;
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  Widget build(BuildContext context) {
    Widget headline = Container(
      width: double.infinity,
      alignment: Alignment.center,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Text(
          tmp,
          style: TextStyle(
            color: Colors.black,
            fontSize: 20,
            decoration: TextDecoration.none,
            fontWeight: FontWeight.normal,
            fontFamily: "MiSans",
          ),
        ),
      ),
    );
    return TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      curve: Cubic(0.42, 0.00, 0.31, 1.00),
      duration: Duration(milliseconds: 700),
      builder: (context, value, child) {
        return Container(
          color: Colors.grey[50],
          child: Stack(
            children: [
              _Background(),
              Center(
                child: Container(
                  constraints: BoxConstraints(maxHeight: 430, maxWidth: 375),
                  margin: EdgeInsets.symmetric(
                    vertical: 40 + value * 170,
                    horizontal: 30,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.all(Radius.circular(20)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey,
                        spreadRadius: 1.0,
                        blurRadius: 5.0,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.all(20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              headline,
                              SizedBox(
                                width: 60,
                                height: 60,
                                child: CircularProgressIndicator(value: value_),
                              ),
                              if (error_text != null) ...[
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    error_text!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.redAccent,
                                      fontSize: 12,
                                      fontFamily: "MiSans",
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    setState(() {
                                      error_text = null;
                                      ignore_button = true;
                                      tmp = "下载中……";
                                      value_ = null;
                                    });
                                    _start();
                                  },
                                  child: const Text("重试下载"),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.all(5.0),
                        alignment: Alignment.topCenter,
                        height: 80,
                        child: IgnorePointer(
                          ignoring: ignore_button,
                          child: TextButton(
                            style: ButtonStyle(
                              backgroundColor: WidgetStateProperty.resolveWith((
                                states,
                              ) {
                                if (ignore_button) {
                                  return Colors.grey[400];
                                } else {
                                  return Colors.blue[100];
                                }
                              }),
                            ),
                            onPressed: () {
                              anim.FadeAndSlideTransition(
                                context,
                                widget.next_page,
                                duration: Duration(milliseconds: 300),
                              );
                            },
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 40,
                              ),
                              child: Text(
                                "下一步",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.black87,
                                  fontFamily: "MiSans",
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class Debug_widget extends StatelessWidget {
  const Debug_widget({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: Colors.white,
        child: GestureDetector(
          onTap: () {
            Navigator.pop(context);
          },
          child: Text("123"),
        ),
      ),
    );
  }
}
