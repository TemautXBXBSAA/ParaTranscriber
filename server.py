# -*- coding: utf-8 -*-
"""
Flask API server used by the Flutter UI.

Endpoints:
    GET  /api/health           -> server alive
    GET  /api/version          -> version info
    POST /api/models/download  -> start model download task
    POST /api/asr/process      -> start ASR task
    POST /api/asr/stop         -> request stop of the current ASR task
    POST /api/asr/srt          -> generate SRT from a previous result
    GET  /api/tasks/<task_id>  -> poll task progress/result
    POST /api/shutdown         -> stop the server (used when the UI exits)

Run:
    python server.py [--port 5000]
"""

import argparse
import json
import os
import sys
import threading
import time
import traceback
import uuid
from typing import Any, Dict, Optional

from flask import Flask, jsonify, request

ROOT = os.path.dirname(os.path.abspath(__file__))
if ROOT not in sys.path:
    sys.path.insert(0, ROOT)

from src.asr_process import asr_process, StopRequested
from src.asr_process import tokenizer, correct
from src.srt import srt_generate
from src.log import Logger,INFO

app = Flask(__name__)
logger = Logger("main","log/main.log")
logger.setLevel(INFO)

defult_max_end_sil = 1000 #You can adjust this value to your needs
PUNCT_LIGHT_MODEL = (
    "ranger810/sherpa-onnx-punct-ct-transformer-zh-en-vocab272727-2024-04-12-int8"
)
PARA_COMMUNITY_ZH_MODEL = (
    "crazyant/speech_paraformer_asr_nat-zh-cn-16k-common-vocab8358-onnx"
)
PARA_OFFICIAL_TOKENS_SOURCE = (
    "iic/speech_paraformer_asr_nat-zh-cn-16k-common-vocab8358-tensorflow1"
)
PARA_COMMUNITY_ZH_EN_MODEL = (
    "manyeyes/paraformer-large-zh-en-timestamp-int8-onnx-offline"
)

SPECIAL_RENAME_MODELS = {PUNCT_LIGHT_MODEL, PARA_COMMUNITY_ZH_EN_MODEL}
SPECIAL_TOKENS_FROM_OFFICIAL = {PARA_COMMUNITY_ZH_MODEL}
SPECIAL_TXT2JSON_MODELS = {PARA_COMMUNITY_ZH_EN_MODEL}


def _find_file(preferred: str, search_root: str) -> Optional[str]:
    if os.path.isfile(preferred):
        return preferred
    name = os.path.basename(preferred)
    for root, _dirs, files in os.walk(search_root):
        if name in files:
            return os.path.join(root, name)
    return None


def _find_dir(preferred: str, search_root: str) -> Optional[str]:
    if os.path.isdir(preferred):
        return preferred
    name = os.path.basename(preferred)
    for root, dirs, _files in os.walk(search_root):
        if name in dirs:
            return os.path.join(root, name)
    return None


class TaskManager:
    def __init__(self) -> None:
        self._tasks: Dict[str, Dict[str, Any]] = {}
        self._lock = threading.Lock()
        self._stop_event = threading.Event()
        self._asr_lock = threading.Lock()
        self._model_paths: Dict[str, str] = {}
        logger.info("TaskManager initialized")
    def create(self, kind: str, data: Dict[str, Any]) -> str:
        task_id = uuid.uuid4().hex
        logger.info(f"Creating new task: id={task_id}, kind={kind}")
        with self._lock:
            self._tasks[task_id] = {
                "task_id": task_id,
                "kind": kind,
                "status": "running",
                "progress": 0,
                "message": "任务已创建",
                "result": None,
                "error": None,
                "created_at": time.time(),
                "finished_at": None,
            }
        thread = threading.Thread(
            target=self._run, args=(task_id, kind, data), daemon=True
        )
        thread.start()
        logger.debug(f"Task thread started for id={task_id}")
        return task_id

    def get(self, task_id: str) -> Optional[Dict[str, Any]]:
        with self._lock:
            task = self._tasks.get(task_id)
            if task:
                logger.debug(f"Task status requested: id={task_id}, status={task.get('status')}")
            else:
                logger.warning(f"Task not found: id={task_id}")
            return dict(task) if task else None

    def update(self, task_id: str, **kwargs: Any) -> None:
        with self._lock:
            if task_id in self._tasks:
                self._tasks[task_id].update(kwargs)
                status = kwargs.get('status')
                progress = kwargs.get('progress')
                message = kwargs.get('message')
                if status or message:
                    logger.debug(f"Task updated: id={task_id}, status={status}, progress={progress}, msg={message}")
            else:
                logger.warning(f"Attempted to update non-existent task: id={task_id}")
    def stop_current(self) -> None:
        logger.info("Stop request received for current ASR task")
        self._stop_event.set()

    def _run(self, task_id: str, kind: str, data: Dict[str, Any]) -> None:
        logger.info(f"Starting task execution: id={task_id}, kind={kind}")
        try:
            if kind == "download_models":
                self._download_models(task_id, data)
            elif kind == "asr_process":
                self._asr_process(task_id, data)
            else:
                raise ValueError(f"Unknown task kind: {kind}")
        except StopRequested:
            logger.info(f"Task stopped by user: id={task_id}")
            self.update(
                task_id,
                status="stopped",
                message="处理已停止",
                finished_at=time.time(),
            )
        except Exception as exc:  # noqa: BLE001 - keep server alive
            logger.error(f"Task failed: id={task_id}, error={exc}", exc_info=True)
            traceback.print_exc()
            self.update(
                task_id,
                status="error",
                progress=100,
                message=f"错误: {exc}",
                error=str(exc),
                finished_at=time.time(),
            )
    def _download_models(self, task_id: str, data: Dict[str, Any]) -> None:
        raw = data.get("models", data)
        model_ids = {
            "paraformer": raw.get("paraformer") or raw.get("asr") or raw.get("Parafomer"),
            "punctuation": raw.get("punctuation")
            or raw.get("ct-transformer")
            or raw.get("Ponctuation"),
            "vad": raw.get("vad") or raw.get("fsmn-vad") or raw.get("FsmnVAD"),
        }
        missing = [k for k, v in model_ids.items() if not v]
        if missing:
            logger.error(f"Missing model parameters for task {task_id}: {missing}")
            raise ValueError(f"缺少模型参数: {', '.join(missing)}")
        
        logger.info(f"Starting model download for task {task_id}: paraformer={model_ids['paraformer']}, punc={model_ids['punctuation']}, vad={model_ids['vad']}")

        model_dir = os.path.join(ROOT, "model")
        os.makedirs(model_dir, exist_ok=True)

        result: Dict[str, str] = {}
        items = [
            ("paraformer", model_ids["paraformer"]),
            ("punctuation", model_ids["punctuation"]),
            ("vad", model_ids["vad"]),
        ]
        total = len(items)
        for index, (key, model_id) in enumerate(items, start=1):
            logger.info(f"Downloading model [{index}/{total}]: {model_id}")
            self.update(task_id, message=f"正在下载 {model_id} …", progress=int((index - 1) * 100 / total))
            path = self._download_single(model_id, model_dir)
            result[key] = path
            logger.info(f"Model downloaded successfully: {key} -> {path}")
            self.update(
                task_id,
                message=f"已完成 {model_id}",
                progress=int(index * 100 / total),
            )

        with self._lock:
            self._model_paths = result
        try:
            logger.info("Writing model configuration to file...")
            self._write_model_cfg(result)
            logger.info("Model configuration written successfully")
        except Exception as exc:  # noqa: BLE001 - cfg is auxiliary
            logger.warning(f"Failed to write model_cfg.py: {exc}", exc_info=True)
            print(f"Warning: 无法写入 model_cfg.py: {exc}")
        
        logger.info(f"Model download task completed: id={task_id}")
        self.update(
            task_id,
            status="done",
            progress=100,
            message="模型下载完成",
            result=result,
            finished_at=time.time(),
        )

    @staticmethod
    def _download_single(model_id: str, model_dir: str) -> str:
        logger.debug(f"Downloading single model: {model_id}")
        try:
            from modelscope.hub.snapshot_download import snapshot_download
        except Exception as exc:  # pragma: no cover - depends on environment
            logger.error("ModelScope not installed")
            raise RuntimeError("未安装 modelscope，请先执行 pip install modelscope") from exc

        folder_name = model_id.split("/")[-1]
        local_dir = os.path.join(model_dir, folder_name)
        logger.debug(f"Target local directory: {local_dir}")
        
        downloaded_dir = snapshot_download(
            model_id, cache_dir=model_dir, local_dir=local_dir
        )
        if downloaded_dir:
            local_dir = str(downloaded_dir)
            logger.debug(f"Snapshot downloaded to: {local_dir}")
        if model_id in SPECIAL_RENAME_MODELS:
            logger.info(f"Applying special rename processing for model: {model_id}")
            TaskManager._rename_quant_model(local_dir)
        if model_id in SPECIAL_TOKENS_FROM_OFFICIAL:
            logger.info(f"Fetching official tokens for model: {model_id}")
            local_dir = TaskManager._fetch_official_tokens(local_dir, model_dir)
        if model_id in SPECIAL_TXT2JSON_MODELS:
            logger.info(f"Converting tokens.txt to json for model: {model_id}")
            TaskManager._tokens_txt_to_json(local_dir)

        logger.debug(f"Model processing finished for: {model_id}")
        return local_dir

    @staticmethod
    def _rename_quant_model(local_dir: str) -> None:
        source = os.path.join(local_dir, "model.int8.onnx")
        target = os.path.join(local_dir, "model_quant.onnx")
        if os.path.exists(source) and not os.path.exists(target):
            logger.debug(f"Renaming {source} to {target}")
            os.rename(source, target)
        else:
            logger.debug(f"Rename skipped: source exists={os.path.exists(source)}, target exists={os.path.exists(target)}")

    @staticmethod
    def _fetch_official_tokens(local_dir: str, model_dir: str) -> str:
        target = os.path.join(local_dir, "tokens.json")
        if os.path.exists(target):
            logger.debug("tokens.json already exists, skipping fetch")
            return local_dir

        logger.info(f"Fetching tokens.json from official source: {PARA_OFFICIAL_TOKENS_SOURCE}")
        try:
            from modelscope.hub.snapshot_download import snapshot_download
        except Exception as exc:
            logger.error("ModelScope not installed, cannot fetch tokens")
            raise RuntimeError(
                "未安装 modelscope，无法拉取官方 tokens.json"
            ) from exc
        official_dir = snapshot_download(
            PARA_OFFICIAL_TOKENS_SOURCE,
            cache_dir=model_dir,
            allow_file_pattern="tokens.json",
        )
        if not official_dir:
            logger.error(f"Failed to download official model dir for tokens: {PARA_OFFICIAL_TOKENS_SOURCE}")
            raise RuntimeError(f"无法从 {PARA_OFFICIAL_TOKENS_SOURCE} 拉取 tokens.json")

        source = _find_file(os.path.join(str(official_dir), "tokens.json"), model_dir)
        if not source:
            logger.error(f"tokens.json not found in official model dir: {official_dir}")
            raise RuntimeError(f"官方模型中未找到 tokens.json: {official_dir}")

        import shutil
        logger.debug(f"Copying tokens.json from {source} to {target}")
        shutil.copyfile(source, target)
        return local_dir

    @staticmethod
    def _tokens_txt_to_json(local_dir: str) -> None:
        txt_path = os.path.join(local_dir, "tokens.txt")
        json_path = os.path.join(local_dir, "tokens.json")
        if not os.path.exists(txt_path):
            logger.error(f"tokens.txt not found for conversion: {txt_path}")
            raise FileNotFoundError(f"特殊模型缺少 tokens.txt: {txt_path}")

        logger.debug(f"Converting {txt_path} to JSON")
        import json
        with open(txt_path, "r", encoding="utf-8") as f:
            token_list = [line.strip() for line in f.readlines()]
        if not token_list:
            logger.error(f"tokens.txt is empty: {txt_path}")
            raise RuntimeError(f"tokens.txt 内容为空: {txt_path}")

        with open(json_path, "w", encoding="utf-8") as f_json:
            json.dump(token_list, f_json, indent=4, ensure_ascii=False)
        logger.debug(f"tokens.json created successfully at {json_path}")

    @staticmethod
    def _write_model_cfg(result: Dict[str, str]) -> None:
        if os.path.exists("runtime"):
            cfg_path = os.path.join(ROOT,"runtime","src","model_cfg.py")
        else:
            cfg_path = os.path.join(ROOT,"model_cfg.py")
        
        logger.debug(f"Writing model config to: {cfg_path}")
        old_lines: list[str] = []
        if os.path.exists(cfg_path):
            with open(cfg_path, "r", encoding="utf-8") as f:
                old_lines = f.readlines()
            logger.debug(f"Read {len(old_lines)} lines from existing config")

        replacements = {
            "ASR": result["paraformer"],
            "CTC": result["punctuation"],
            "VAD": result["vad"],
        }
        new_lines: list[str] = []
        replaced: set[str] = set()
        for line in old_lines:
            stripped = line.strip()
            key = next(
                (
                    k
                    for k in replacements
                    if stripped.startswith(f"{k} =") or stripped.startswith(f"{k}=")
                ),
                None,
            )
            if key is not None:
                if key not in replaced:
                    new_lines.append(f'{key} = r"{replacements[key]}"\n')
                    replaced.add(key)
            else:
                new_lines.append(line)
        for key, path in replacements.items():
            if key not in replaced:
                new_lines.append(f'{key} = r"{path}"\n')

        if not any(line.strip().startswith("ASR_LIGHT") for line in new_lines):
            new_lines.append(
                'ASR_LIGHT = r"model\\speech_paraformer_asr_nat-zh-cn-16k-common-vocab8358-onnx"\n'
            )

        with open(cfg_path, "w", encoding="utf-8") as f:
            f.write("# Auto-generated by server.py\n")
            f.writelines(new_lines)
        logger.debug("Model config file written successfully")
    def _load_ui_config_models(self) -> None:
        """从 ui_config.json 读取首次运行选择的模型名，按 model/<folder> 定位模型目录。"""
        cfg_path = os.path.join(ROOT, "ui_config.json")
        if not os.path.exists(cfg_path):
            logger.debug("ui_config.json not found, skipping UI config load")
            return
        try:
            logger.debug("Loading model paths from ui_config.json")
            with open(cfg_path, "r", encoding="utf-8") as f:
                data = json.load(f)
            models = data.get("models") or {}
            model_dir = os.path.join(ROOT, "model")
            result: Dict[str, str] = {}
            mapping = {
                "paraformer": models.get("paraformer"),
                "punctuation": models.get("punctuation"),
                "vad": models.get("vad"),
            }
            for key, model_id in mapping.items():
                if not model_id:
                    continue
                folder = str(model_id).split("/")[-1]
                path = os.path.join(model_dir, folder)
                if not os.path.isdir(path):
                    path = _find_dir(path, model_dir) or path
                if os.path.isdir(path):
                    result[key] = path
                    logger.debug(f"Found model path in UI config: {key} -> {path}")
            
            if len(result) == 3:
                with self._lock:
                    self._model_paths = result
                logger.info("Model paths loaded successfully from ui_config.json")
            else:
                logger.warning(f"Incomplete model paths from ui_config.json: {list(result.keys())}")
        except Exception as e:
            logger.warning(f"Failed to load ui_config.json: {e}", exc_info=True)
            pass

    def _asr_process(self, task_id: str, data: Dict[str, Any]) -> None:
        global defult_max_end_sil
        with self._asr_lock:
            logger.info(f"Starting ASR process for task: {task_id}")
            self._stop_event.clear()

            file_path = data.get("file_path", "")
            if not file_path or not os.path.isfile(file_path):
                logger.error(f"Audio file not found: {file_path}")
                raise FileNotFoundError(f"音频文件不存在: {file_path}")
            logger.info(f"Processing audio file: {file_path}")

            if not self._model_paths:
                logger.info("No cached model paths, attempting to load from UI config")
                self._load_ui_config_models()

            model_paths = data.get("model_paths") or {}
            para_path = model_paths.get("paraformer") or self._model_paths.get("paraformer")
            punc_path = model_paths.get("punctuation") or self._model_paths.get("punctuation")
            vad_path = model_paths.get("vad") or self._model_paths.get("vad")

            logger.debug(f"Resolved initial model paths: para={para_path}, punc={punc_path}, vad={vad_path}")
            if not (para_path and punc_path and vad_path):
                logger.info("Missing some model paths, falling back to model_cfg.py")
                try:
                    from model_cfg import ASR, CTC, VAD
                    para_path = para_path or ASR
                    punc_path = punc_path or CTC
                    vad_path = vad_path or VAD
                    logger.debug(f"Fallback model paths: para={para_path}, punc={punc_path}, vad={vad_path}")
                except Exception as e:
                    logger.warning(f"Failed to import model_cfg.py: {e}")
                    pass

            def resolve_model_path(path: Optional[str]) -> Optional[str]:
                if not path:
                    return path
                if os.path.isabs(path):
                    return path
                resolved = os.path.join(ROOT, path)
                logger.debug(f"Resolving relative path: {path} -> {resolved}")
                return resolved

            para_path = resolve_model_path(para_path)
            punc_path = resolve_model_path(punc_path)
            vad_path = resolve_model_path(vad_path)

            if not (para_path and punc_path and vad_path):
                logger.error("Missing model paths after resolution")
                raise RuntimeError("缺少模型路径，请先在界面中完成模型下载")
            
            for label, path in [
                ("Paraformer", para_path),
                ("CT-Transformer", punc_path),
                ("FSMN-VAD", vad_path),
            ]:
                if not os.path.isdir(path):
                    logger.error(f"{label} model directory does not exist: {path}")
                    raise FileNotFoundError(f"{label} 模型目录不存在: {path}")
                else:
                    logger.debug(f"{label} model directory verified: {path}")

            options = data.get("options") or {}
            logger.info(f"Initializing ASR process with options: {options}")
            asr = asr_process(
                paraformer_model_folder=para_path,
                ctransformer_model_folder=punc_path,
                fsmn_vad_model_folder=vad_path,
                cache_folder=options.get("cache_folder"),
                device_id=int(options.get("device_id", -1)),
                intra_op_num_threads=int(options.get("intra_op_num_threads", 4)),
                max_end_sil=int(options.get("max_end_sil", defult_max_end_sil)),
                batch_size=int(options.get("batch_size", 4)),
                quantize=options.get("quantize", [True, True, True]),
            )

            def progress_callback(percent: int, message: str):
                if self._stop_event.is_set():
                    logger.info("Stop event detected in progress callback")
                    self.update(
                        task_id,
                        status="stopped",
                        progress=percent,
                        message="已请求停止，正在退出…",
                    )
                    return False
                if percent % 10 == 0 or "Error" in message:
                    logger.debug(f"ASR Progress: {percent}% - {message}")
                self.update(task_id, progress=percent, message=message)
                return True

            logger.info("Starting ASR inference...")
            result = asr.run(file_path, progress_callback=progress_callback)
            logger.info("ASR inference completed, generating SRT...")
            srt = asr.srt_genaration(result["result"], result["packed_cache"])
            
            logger.info(f"ASR task completed successfully: id={task_id}")
            self.update(
                task_id,
                status="done",
                progress=100,
                message="处理完成",
                result={
                    "result": result["result"],
                    "packed_cache": {
                        "tokens": result["packed_cache"][0],
                        "timestamps": result["packed_cache"][1],
                    },
                    "srt": srt,
                },
                finished_at=time.time(),
            )


manager = TaskManager()
@app.after_request
def add_cors_headers(response):
    response.headers["Access-Control-Allow-Origin"] = "*"
    response.headers["Access-Control-Allow-Headers"] = "Content-Type"
    response.headers["Access-Control-Allow-Methods"] = "GET, POST, OPTIONS"
    return response


@app.route("/api/health", methods=["GET", "OPTIONS"])
def health():
    if request.method == "OPTIONS":
        return ("", 204)
    logger.debug("Health check requested")
    return jsonify({"status": "ok", "version": "0.1.0"})


@app.route("/api/version", methods=["GET"])
def version():
    logger.debug("Version info requested")
    return jsonify({"status": "success", "version": "0.1.0"})


@app.route("/api/models/download", methods=["POST", "OPTIONS"])
def download_models():
    if request.method == "OPTIONS":
        return ("", 204)
    data = request.get_json(force=True, silent=True) or {}
    logger.info(f"Received download request: {data}")
    task_id = manager.create("download_models", data)
    return jsonify({"status": "success", "task_id": task_id})


@app.route("/api/asr/process", methods=["POST", "OPTIONS"])
def start_asr():
    if request.method == "OPTIONS":
        return ("", 204)
    data = request.get_json(force=True, silent=True) or {}
    if not data.get("file_path"):
        logger.warning("ASR request missing file_path")
        return jsonify({"status": "error", "message": "缺少 file_path"}), 400
    logger.info(f"Received ASR process request for file: {data.get('file_path')}")
    task_id = manager.create("asr_process", data)
    return jsonify({"status": "success", "task_id": task_id})


@app.route("/api/asr/stop", methods=["POST", "OPTIONS"])
def stop_asr():
    if request.method == "OPTIONS":
        return ("", 204)
    logger.info("Received ASR stop request")
    manager.stop_current()
    return jsonify({"status": "success", "message": "已发送停止请求"})


@app.route("/api/asr/srt", methods=["POST", "OPTIONS"])
def generate_srt():
    if request.method == "OPTIONS":
        return ("", 204)
    data = request.get_json(force=True, silent=True) or {}
    text = data.get("result") or data.get("text") or ""
    packed = data.get("packed_cache") or {}
    tokens = packed.get("tokens") or []
    timestamps = packed.get("timestamps") or []
    
    if not text:
        logger.warning("SRT generation request missing result/text")
        return jsonify({"status": "error", "message": "缺少 result/text"}), 400
    if not tokens or not timestamps:
        logger.warning("SRT generation request missing packed_cache")
        return jsonify({"status": "error", "message": "缺少 packed_cache"}), 400
    
    logger.info("Generating SRT from provided data")
    try:
        packed_tuple = (tokens, timestamps)
        tokenized = tokenizer(text)
        corrected = correct(packed_tuple, tokenized)
        srt = srt_generate(corrected)
        logger.info("SRT generated successfully")
        return jsonify({"status": "success", "srt": srt})
    except Exception as exc:
        logger.error(f"Failed to generate SRT: {exc}", exc_info=True)
        return jsonify({"status": "error", "message": str(exc)}), 500


@app.route("/api/tasks/<task_id>", methods=["GET", "OPTIONS"])
def task_status(task_id: str):
    if request.method == "OPTIONS":
        return ("", 204)
    task = manager.get(task_id)
    if task is None:
        return jsonify({"status": "error", "message": "任务不存在"}), 404
    return jsonify({"status": "success", "task": task})



@app.route("/api/shutdown", methods=["POST", "OPTIONS"])
def shutdown():
    if request.method == "OPTIONS":
        return ("", 204)
    logger.info("Shutdown request received")
    def _shutdown() -> None:
        time.sleep(0.5)
        logger.info("Exiting server process")
        os._exit(0)
    threading.Thread(target=_shutdown, daemon=True).start()
    return jsonify({"status": "success", "message": "服务器即将退出"})

import socket
def is_port_in_use(host: str, port: int) -> bool:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        try:
            s.bind((host, port))
            return False
        except OSError:
            return True


def parse_args(argv=None):
    parser = argparse.ArgumentParser(description="Flutter/Python communication server")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=5000)
    parser.add_argument("--debug", action="store_true")
    return parser.parse_args(argv)


if __name__ == "__main__":
    args = parse_args()
    logger.info(f"Server starting arguments: host={args.host}, port={args.port}, debug={args.debug}")
    print(f"Python server starting on http://{args.host}:{args.port}")
    if is_port_in_use(host=args.host, port=args.port):
        logger.error(f"Port {args.port} is already in use on {args.host}. Exiting.")
        exit()
    logger.info("Starting Flask app...")
    app.run(host=args.host, port=args.port, debug=args.debug, threaded=True)
