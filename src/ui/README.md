# ui

Flutter 桌面端 UI，通过 HTTP JSON 与 Python 后端通讯。

## 通讯说明

- Python 服务端：项目根目录 `server.py`（`text_server.py` 为兼容入口）。
- Flutter 客户端：`lib/connect.dart` 中的 `PythonBridge`。
- 启动时优先连接 `http://127.0.0.1:5000`，失败则自动寻找项目根目录的
  `.venv` 并启动 `server.py`；若仍失败，界面会进入 `404page.dart` 手动输入地址。
- 首次运行通过项目根目录 `ui_config.json` 记录；首次下载模型后会写入所选模型名，
  后续启动直接进入功能主界面并自动加载 Python。

主要 API：

- `GET /api/health`
- `POST /api/models/download`
- `POST /api/asr/process`
- `POST /api/asr/stop`
- `POST /api/asr/srt`
- `GET /api/tasks/<task_id>`
- `POST /api/shutdown`  （桌面端退出时通知后端并退出）

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
