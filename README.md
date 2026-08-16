# Paraformer ASR - ParaTranscriber

An offline, GPU-free automatic speech recognition (ASR) toolchain that converts audio into plain text or timestamped subtitles (`.srt`). It runs entirely on your machine using ONNX Runtime and can also be driven through a local API or a Flutter desktop UI.

中文说明见 [README.zh-CN.md](README.zh-CN.md).

## Overview

This project wraps Alibaba's **Paraformer** (offline non-autoregressive ASR), **FSMN-VAD** (voice activity detection) and a **CT-Transformer** punctuation model into a single recognizer, all exported to ONNX for CPU-friendly inference. The pipeline is:

1. Load audio and, if needed, transcode it to a 16 kHz mono WAV.
2. Run **FSMN-VAD** to find speech segments.
3. Cut the audio into speech segments and run **Paraformer** for recognition.
4. Merge segment tokens, attach timestamps, and restore punctuation with the CT-Transformer model.
5. Return the final text and/or an `.srt` subtitle file.

## Features

- **Fully offline** — no cloud service; models are downloaded once and cached locally.
- **ONNX Runtime inference** — works on CPU.
- **Chinese + English** recognition and punctuation restoration.
- Two output modes: raw transcription text and timed `.srt` subtitles.
- Multiple front-ends:
  - A **Flutter desktop UI** (`src/ui`) that talks to the Python backend over HTTP.
  - A **Flask REST API** (`server.py`).
  - A lightweight **CLI** (`quick_run.py`) that transcribes audio files in the working directory.
- Model management via [ModelScope](https://modelscope.cn) with automatic download.

## Project Structure

```
Paraformer_asr/
├── server.py            Flask REST API served to the Flutter UI
├── quick_run.py         Minimal CLI entry point
├── requirements.txt     Python dependencies
├── src/
│   ├── asr_process.py   Top-level ASR pipeline
│   ├── funasr_api.py    ONNX inference wrappers
│   ├── funasr_onnx/     ONNX runtime bindings for the three models
│   ├── srt.py           SRT subtitle generation
│   ├── model_cfg.py     Model paths / configuration
│   └── ui/              Flutter desktop UI
├── model/               Downloaded model folders
├── cache/               Temporary/cached files
└── log/                 Log output
```

## Requirements

- Python 3.x
- [FFmpeg](https://ffmpeg.org/) available on `PATH` (used to transcode audio to wav)
- The Python packages listed in `requirements.txt`

## Installation

```bash
# 1) Create and activate a virtual environment (recommended)
python -m venv .venv
.\.venv\Scripts\activate        # Windows
# source .venv/bin/activate     # macOS / Linux

# 2) Install dependencies
pip install -r requirements.txt

# 3) (Optional) make sure ffmpeg is on PATH
ffmpeg -version
```

### Build the Flutter desktop UI (optional)

The Flutter desktop client lives in `src/ui`. To build a runnable Windows desktop app from it:

```bash
cd src/ui

# Fetch package dependencies
flutter pub get

# Build a Windows release
flutter build windows --release

# (Health check) List supported device targets
flutter devices
```

The release executable is produced under `src/ui/build/windows/x64/runner/Release/`. You can also run it directly from your IDE or with:

```bash
flutter run -d windows
```

When launched it connects to the Python backend (see the [Flutter UI](#flutter-desktop-ui) section for how it locates `server.py`).

## Usage

### CLI quick run

Drop audio files (`.mp3`, `.wav`, `.flac`, `.m4a`, `.aac`, `.wma`, `.ogg`, `.mp4`) in the project root, then:

```bash
python quick_run.py
```

A menu lets you pick a file by number or name. Default action prints the transcription to the console and writes a `.txt` file; use `srt <file>` to produce a `.srt` subtitle file instead.

### Flask API server

```bash
python server.py [--port 5000]
```

Main endpoints:

| Method | Endpoint                  | Description                              |
|--------|---------------------------|------------------------------------------|
| GET    | `/api/health`             | Health check                            |
| GET    | `/api/version`            | Version info                            |
| POST   | `/api/models/download`    | Start a model download task            |
| POST   | `/api/asr/process`        | Start an ASR task                      |
| POST   | `/api/asr/stop`           | Request to stop the current ASR task   |
| POST   | `/api/asr/srt`            | Generate SRT from a previous result    |
| GET    | `/api/tasks/<task_id>`    | Poll task progress / result            |
| POST   | `/api/shutdown`           | Stop the server (called on UI exit)    |

## Models

The following ONNX models are downloaded and cached under `model/` (they are installed automatically on first use):

- **Paraformer** — `speech_paraformer_asr_nat-zh-cn-16k-common-vocab8358-onnx` (Chinese) / `-large-vad-punc` variant. Optional `zh-en` community model.
- **FSMN-VAD** — `speech_fsmn_vad_zh-cn-16k-common-onnx`
- **CT-Transformer punctuation** — `sherpa-onnx-punct-ct-transformer-zh-en-vocab272727-2024-04-12-int8`

## Language

- **English** — this file, `README.md`
- **中文** — [README.zh-CN.md](README.zh-CN.md)

## License

This repository is for reference and learning purposes. The recognition models are provided by their respective upstream authors (Paraformer by Alibaba DAMO and ModelScope; punctuation/VAD models from the sherpa-onnx / FunASR ecosystem). Please respect each upstream project's own license.

This software uses the MiSans font, designed by Xiaomi, licensed under the Apache License 2.0.
