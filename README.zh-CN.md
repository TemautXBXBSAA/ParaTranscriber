# Paraformer ASR 语音识别 - ParaTranscriber

一个完全离线、无需 GPU 的自动语音识别（ASR）工具链，可把音频转换成纯文本或带时间轴的字幕（`.srt`）。全部推理都在本机完成，基于 ONNX Runtime，既可通过本地 API 调用，也可通过 Flutter 桌面界面操作。

English version: [README.md](README.md)

## 项目简介

本项目将阿里巴巴的 **Paraformer**（离线非自回归语音识别）、**FSMN-VAD**（语音活动检测）和 **CT-Transformer** 标点模型封装为一个完整的识别器，并全部导出为 ONNX，适合 CPU 推理。整体流程如下：

1. 加载音频，必要时转码为 16 kHz 单声道 WAV。
2. 用 **FSMN-VAD** 检出语音片段。
3. 按片段切分音频并运行 **Paraformer** 进行识别。
4. 合并片段 token、附上时间戳，再用 CT-Transformer 模型恢复标点。
5. 输出最终文本和/或 `.srt` 字幕文件。

## 功能特性

- **完全离线**——无需云服务，模型只在首次使用时下载并本地缓存。
- **ONNX Runtime 推理**——纯 CPU 可跑。
- **中英文**识别与标点恢复。
- 两种输出模式：纯转写文本，以及带时间戳的 `.srt` 字幕。
- 多种使用方式：
  - **Flutter 桌面界面**（`src/ui`），通过 HTTP 与 Python 后端通信。
  - **Flask REST API**（`server.py`）。
  - 轻量 **命令行**（`quick_run.py`），一键转写当前目录下的音频。
- 模型通过 [ModelScope](https://modelscope.cn) 自动下载与管理。

## 目录结构

```
Paraformer_asr/
├── server.py            Flask REST API，供 Flutter 界面调用
├── quick_run.py         极简命令行入口
├── requirements.txt     Python 依赖
├── src/
│   ├── asr_process.py   顶层 ASR 流程
│   ├── funasr_api.py    ONNX 推理封装
│   ├── funasr_onnx/     三个模型的 ONNX Runtime 绑定
│   ├── srt.py           SRT 字幕生成
│   ├── model_cfg.py     模型路径 / 配置
│   └── ui/              Flutter 桌面界面
├── model/               已下载的模型目录（按需创建）
├── cache/               临时 / 缓存文件
└── log/                 日志输出
```

## 环境要求

- Python 3.x
- [FFmpeg](https://ffmpeg.org/) 已加入 `PATH`（用于把音频转码为 wav）
- `requirements.txt` 中列出的 Python 包

## 安装

```bash
# 1) 创建并激活虚拟环境（推荐）
python -m venv .venv
.\.venv\Scripts\activate        # Windows
# source .venv/bin/activate     # macOS / Linux

# 2) 安装依赖
pip install -r requirements.txt

# 3)（可选）确认 ffmpeg 已在 PATH 中
ffmpeg -version
```

### 构建 Flutter 桌面界面（可选）

Flutter 桌面客户端位于 `src/ui`。要从中构建可运行的 Windows 桌面应用：

```bash
cd src/ui

# 拉取依赖
flutter pub get

# 构建 Windows 发布版
flutter build windows --release

#（可选）查看支持的设备目标
flutter devices
```

发布版可执行文件生成在 `src/ui/build/windows/x64/runner/Release/` 下。也可以用 IDE 直接运行，或执行：

```bash
flutter run -d windows
```

启动后会连接 Python 后端（如何定位 `server.py` 见下文「Flutter 桌面界面」一节）。

## 使用方法

### 命令行快速运行

把音频文件（`.mp3`、`.wav`、`.flac`、`.m4a`、`.aac`、`.wma`、`.ogg`、`.mp4`）放到项目根目录，然后：

```bash
python quick_run.py
```

菜单中可按编号或文件名选择文件。默认操作会把转写结果打印到控制台并写入 `.txt` 文件；输入 `srt <文件>` 可生成 `.srt` 字幕文件。

### Flask API 服务

```bash
python server.py [--port 5000]
```

主要接口：

| 方法 | 接口                     | 说明                                |
|------|--------------------------|-------------------------------------|
| GET  | `/api/health`            | 健康检查                          |
| GET  | `/api/version`           | 版本信息                          |
| POST | `/api/models/download`   | 启动模型下载任务                  |
| POST | `/api/asr/process`       | 启动识别任务                      |
| POST | `/api/asr/stop`          | 请求停止当前识别任务              |
| POST | `/api/asr/srt`           | 由上一次结果生成 SRT 字幕         |
| GET  | `/api/tasks/<task_id>`   | 轮询任务进度 / 结果              |
| POST | `/api/shutdown`          | 关闭后端服务（UI 退出时调用）    |

## 模型

以下 ONNX 模型会下载并缓存到 `model/` 目录（首次使用时自动安装）：

- **Paraformer** —— `speech_paraformer_asr_nat-zh-cn-16k-common-vocab8358-onnx`（中文）/ `-large-vad-punc` 变体，以及可选的 `zh-en` 社区模型。
- **FSMN-VAD** —— `speech_fsmn_vad_zh-cn-16k-common-onnx`
- **CT-Transformer 标点** —— `sherpa-onnx-punct-ct-transformer-zh-en-vocab272727-2024-04-12-int8`

## 语言 / Language

- **English** —— [README.md](README.md)
- **中文** —— 本文件 `README.zh-CN.md`

## 许可证

本项目仅作参考与学习用途。识别模型由各上游作者提供（Paraformer 来自阿里达摩院与 ModelScope；标点 / VAD 模型来自 sherpa-onnx / FunASR 生态）。请各自遵守对应上游项目的许可证。

本软件使用了 MiSans 字体，由 Xiaomi 设计，采用 Apache License 2.0 授权。
