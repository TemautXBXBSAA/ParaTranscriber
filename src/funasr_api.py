import librosa
import numpy as np
import soundfile as sf
import os
try:
    from .tempfile_get import CACHE_DIR, set_cache_folder
    from .funasr_onnx import Paraformer,CT_Transformer,Fsmn_vad
except ImportError:
    from tempfile_get import CACHE_DIR, set_cache_folder
    from funasr_onnx import Paraformer,CT_Transformer,Fsmn_vad
    
from typing import Union,List,Dict

__all__ = [
    "Paraformer_api",
    "FsmnVAD_api",
    "CTtransformer_api",
    "cut_wav",
    "set_cache_folder",
]

PREHET_FILE = "static/preheat.wav"

class Paraformer_api:
    def __init__(self, model_folder:str, batch_size:int=4, device_id:int=-1, quantize = True, intra_op_num_threads:int = 4) -> None:
        '''If you want to set cache folder, please use set_cache_folder(cache_folder) to set the folder path.'''
        self.session = Paraformer(
            model_folder,
            quantize=quantize,
            batch_size=batch_size,
            device_id=device_id,
            cache_dir=CACHE_DIR,
            intra_op_num_threads=intra_op_num_threads
            )
        self.batchsize = batch_size
    def infer(self, wav: Union[str, np.ndarray, List[str]]) -> List[Dict[str, List[str]]]:
        if len(wav) > 8 and self.batchsize < 3: #unknow. But if batch_size is too small, the result will be Incomplete.
            output = []
            for i in range(0, len(wav)):
                try:
                    data = wav[i]
                except:
                    continue
                _ = self.session(data)
                output.extend(_)
            return output
        return self.session(wav)
    def preheat(self) -> None:
        self.session(PREHET_FILE)

class FsmnVAD_api:
    def __init__(self, model_folder:str, max_end_sil:int = 800, device_id:int=-1, quantize = True, intra_op_num_threads:int = 4) -> None:
        '''If you want to set cache folder, please use set_cache_folder(cache_folder) to set the folder path.'''
        self.session = Fsmn_vad(
            model_folder,
            quantize=quantize,
            batch_size=1,
            max_end_sil=max_end_sil,
            device_id=device_id,
            cache_dir=CACHE_DIR,
            intra_op_num_threads=intra_op_num_threads
            )
    def infer(self, audio_in: Union[str, np.ndarray, List[str]]) -> List[List[List[int]]]:
        return self.session(audio_in)

    def preheat(self) -> None:
        self.session(PREHET_FILE)
    
class CTtransformer_api:
    def __init__(self, model_folder:str, batch_size:int=1, device_id:int=-1, quantize = True, intra_op_num_threads:int = 4):
        '''If you want to set cache folder, please use set_cache_folder(cache_folder) to set the folder path.'''
        self.session = CT_Transformer(
            model_folder,
            quantize=quantize,
            batch_size=batch_size,
            device_id=device_id,
            cache_dir=CACHE_DIR,
            intra_op_num_threads=intra_op_num_threads
        )
    def infer(self, text: Union[str, List[str]]) -> str:
        if isinstance(text, str):
            return self.session(text)[0]
        elif isinstance(text, list):
            return "".join([self.session(item)[0] for item in text])
    def preheat(self) -> None:
        self.infer("滚滚长江东逝水")

def _cut_wav(wav_path: str, fsmn_vad_output: list, fs:int=16000) -> List[np.ndarray]:
    if not fsmn_vad_output or len(fsmn_vad_output) == 0: return []
    try:
        waveform, sr = librosa.load(wav_path, sr=fs)
    except Exception as e:
        print(f"Error loading audio file: {e}")
        return []
    cut_segments = []
    segments = fsmn_vad_output
    if isinstance(segments, list) and len(segments) > 0 and isinstance(segments[0], list) and len(segments[0]) > 0 and isinstance(segments[0][0], list):
        segments = segments[0]
    for segment in segments:
        if len(segment) < 2:
            continue
        start_ms = segment[0]
        end_ms = segment[1]
        start_sample = int(start_ms / 1000.0 * sr)
        end_sample = int(end_ms / 1000.0 * sr)
        cut_audio = waveform[start_sample:end_sample]
        cut_segments.append(cut_audio)
    return cut_segments

def cut_wav(wav_path: str, fsmn_vad_output: list, fs:int = 16000, output_to_cahce:bool = True, output_path:str = "") -> List[str]:
    cut_segments = _cut_wav(wav_path, fsmn_vad_output)
    output_files = []
    if not output_path and output_to_cahce: output_path = CACHE_DIR
    
    for i, cut_segment in enumerate(cut_segments):
        output_file = os.path.join(output_path, f"cut_{i}.wav") if output_path else f"cut_{i}.wav"
        sf.write(output_file, cut_segment, fs)
        output_files.append(output_file)
    return output_files