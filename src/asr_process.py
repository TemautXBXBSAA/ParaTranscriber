from .funasr_api import Paraformer_api, FsmnVAD_api, CTtransformer_api, cut_wav, CACHE_DIR
from .srt import srt_generate
from .utils import is_chinese_text, isChinese, is_us_peaks
from typing import Union,List,Dict,Tuple
import re
from tqdm import tqdm
import os
import subprocess

from .log import Logger,INFO

current_path = os.getcwd()
logger = Logger("asr_process.py",os.path.join(current_path,"log/asr_process.log"))
logger.setLevel(INFO)
logger.info("asr_process.py module loaded.")

PUNCTUATUIN_SET_ZH = "，。？！；:—、"
PUNCTUATUIN_SET_EN = ".,?!;:-"
ALL_PUNCTUATION = PUNCTUATUIN_SET_ZH + PUNCTUATUIN_SET_EN
FFMPEG_COMMAND = "ffmpeg -i {} -ac 1 -ar 16000 {}"

class StopRequested(Exception):
    """Raised inside the ASR pipeline when a stop is requested by the UI/server."""
    pass

class asr_process:
    def __init__(self, paraformer_model_folder: str,
                 ctransformer_model_folder: str,
                 fsmn_vad_model_folder: str,
                 cache_folder: str|None = None,
                 device_id: int = -1,
                 intra_op_num_threads: int = 4,
                 max_end_sil: int = 1000,
                 batch_size: int = 4,
                 quantize: List[bool] = [True,True,True]
                 ):
        """
        Initialize the ASR processing pipeline.

        Args:
            paraformer_model_folder (str): Path to the Paraformer model directory.
            ctransformer_model_folder (str): Path to the CT-Transformer model directory.
            fsmn_vad_model_folder (str): Path to the FSMN-VAD model directory.
            cache_folder (str|None): Directory for caching temporary files. Defaults to None.
            device_id (int): Device ID for inference (-1 for CPU). Defaults to -1.
            intra_op_num_threads (int): Number of threads for intra-op parallelism. Defaults to 4.
            max_end_sil (int): Maximum silence duration at the end of a segment in milliseconds. Defaults to 800.
            batch_size (int): Batch size for CT-Transformer inference. Defaults to 4.
            quantize (List[bool]): Quantization settings for [Paraformer, VAD, CT-Transformer]. Defaults to [True, True, True].
        """
        self.para = Paraformer_api(
            paraformer_model_folder,
            device_id=device_id,
            quantize=quantize[0],
            intra_op_num_threads=intra_op_num_threads)
        self.vad = FsmnVAD_api(
            fsmn_vad_model_folder,
            max_end_sil=max_end_sil,
            device_id=device_id,
            quantize=quantize[1],
            intra_op_num_threads=intra_op_num_threads)
        self.ct = CTtransformer_api(
            ctransformer_model_folder,
            device_id=device_id,
            quantize=quantize[2],
            intra_op_num_threads=intra_op_num_threads,
            batch_size=batch_size)
        
        logger.info("asr_process.py module initialized.")
    def __call__(self, input_audio: str, progress_callback=None):
        '''
        Perform ASR inference on the input audio file.

        Args:
            input_audio (str): Path to the input audio file.
            progress_callback (callable, optional): Called as
                progress_callback(percent: int, message: str). If it returns
                False, a StopRequested exception is raised and processing stops.

        Returns:
            dict: A dictionary containing:
                - "result" (str): The final corrected transcription text.
                - "packed_cache" (Tuple[List[str], List[List[int]]]): Intermediate results including tokens and timestamps.
        '''
        def report(percent: int, message: str):
            if progress_callback is not None:
                if progress_callback(percent, message) is False:
                    raise StopRequested()

        report(0, "开始处理…")
        if not input_audio.endswith(".wav"):
            report(5, "正在转换音频为 WAV…")
            input_audio = convert2wav(input_audio)

        report(20, "正在进行 VAD 语音检测…")
        vad_output = self.vad.infer(input_audio)
        report(35, "正在切分音频片段…")
        wav_list = cut_wav(input_audio, vad_output)

        report(45, "正在运行 Paraformer 识别…")
        para_output = self.para.infer(wav_list)

        report(80, "正在整理时间戳…")
        pack_result_cache = pack(para_output, vad_output)
        report(85, "正在进行标点恢复…")
        ct_result_cache = self.ct.infer("".join(pack_result_cache[0]))
        report(100, "处理完成")
        return {
            "result": ct_result_cache,
            "packed_cache": pack_result_cache,}

    def run(self, input_audio: str, progress_callback=None):
        '''
        Perform ASR inference on the input audio file.

        Args:
            input_audio (str): Path to the input audio file.
            progress_callback (callable, optional): See __call__.

        Returns:
            dict: A dictionary containing:
                - "result" (str): The final corrected transcription text.
                - "packed_cache" (Tuple[List[str], List[List[int]]]): Intermediate results including tokens and timestamps.
        '''
        return self.__call__(input_audio, progress_callback)
    def infer(self, input_audio: str, progress_callback=None):
        '''
        Perform ASR inference on the input audio file.

        Args:
            input_audio (str): Path to the input audio file.
            progress_callback (callable, optional): See __call__.

        Returns:
            dict: A dictionary containing:
                - "result" (str): The final corrected transcription text.
                - "packed_cache" (Tuple[List[str], List[List[int]]]): Intermediate results including tokens and timestamps.
        '''
        return self.__call__(input_audio, progress_callback)
    def srt_genaration(self, ct_result: str, packed_cache: Tuple[List[str], List[List[int]]]) -> str:
        """
        Generate SRT subtitle content from ASR results.

        Args:
            ct_result (str): The corrected transcription text from CT-Transformer.
            packed_cache (Tuple[List[str], List[List[int]]]): A tuple containing original tokens and their corresponding timestamps.

        Returns:
            str: The generated SRT formatted string. Returns an empty string if input is invalid.
        """
        packed_cache_erro = False
        if not isinstance(ct_result, str):
            logger.error("ct_result must be a string.")
            return ""
        if not isinstance(packed_cache, tuple):
            logger.error("Invalid packed_cache input.")
            return ""
        tokens = tokenizer(ct_result)
        result = correct(packed_cache,tokens)
        return srt_generate(result)

def convert2wav(input_file: str):
    """
    Convert an audio file to WAV format with specific parameters (1 channel, 16kHz sample rate).

    Args:
        input_file (str): Path to the source audio file.

    Returns:
        str: Path to the converted WAV file located in the cache directory.
    
    Raises:
        FileNotFoundError: If the input file does not exist.
        RuntimeError: If the conversion fails.
    """
    if not os.path.exists(input_file):
        raise FileNotFoundError(f"Input file not found: {input_file}")
    basename = os.path.basename(input_file).split(".")[0]
    finally_name = f"{basename}_T.wav"
    output_file = os.path.join(CACHE_DIR, finally_name)
    if os.path.exists(output_file): return output_file
    cmd = [
        "ffmpeg",
        "-i", input_file,
        "-ac", "1",
        "-ar", "16000",
        output_file,
    ]

    try:
        result = subprocess.run(
            cmd,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=True
        )
    except subprocess.CalledProcessError as e:
        error_msg = e.stderr.decode('utf-8', errors='ignore') if e.stderr else "Unknown error"
        raise RuntimeError(f"FFmpeg conversion failed for {input_file}: {error_msg}")
    logger.info(f"FFmpeg conversion completed for {input_file}")
    return output_file

def pack(paraformer_result,vad_output) -> Tuple[List[str], List[List[int]]]:
    """
    Pack Paraformer ASR results and VAD output into aligned tokens and timestamps.
    Dispatches to either pack_with_peaks or pack_no_peaks based on the presence of peak information.

    Args:
        paraformer_result: The output from Paraformer inference.
        vad_output: The output from VAD inference.

    Returns:
        Tuple[List[str], List[List[int]]]: A tuple containing a list of tokens and a list of timestamp pairs [start, end].
    """
    if is_us_peaks(paraformer_result):
        return pack_with_peaks(paraformer_result,vad_output)
    else:
        return pack_no_peaks(paraformer_result,vad_output)

def pack_no_peaks(
    paraformer_result: List[Dict[str,Tuple[str,List[str]]]], 
    vad_output: List[List[List[int]]]
) -> Tuple[List[str], List[List[int]]]:
    logger.warning("Warning: The current model does not support precise timeline alignment. Timestamp deviations may occur.")
    tokens = []
    timestamps = []
    if not vad_output or not vad_output[0]: return ([], [])

    time_all = vad_output[0]
    n_time = len(time_all)
    for seg_idx, item in tqdm(enumerate(paraformer_result), desc="Packing result:"):
        if seg_idx >= n_time:
            print(f"Warning: ASR result index {seg_idx} exceeds VAD segments count {n_time}. Skipping.")
            break
        if not isinstance(item, dict):
            continue 

        sentence = item.get("preds", ("", []))
        stamp = time_all[seg_idx]
        if len(stamp) < 2:
            continue
            
        seg_start = stamp[0]
        seg_end = stamp[1]
        seg_duration = seg_end - seg_start
        
        raw_tokens = sentence[1]
        n_tok = len(raw_tokens)
        
        if n_tok == 0:
            continue
        current_time = seg_start
        
        for tok_idx, tok in enumerate(raw_tokens):
            relative_end_pos = (tok_idx + 1) / n_tok
            token_end_time = int(seg_start + relative_end_pos * seg_duration)
            if token_end_time < current_time:
                token_end_time = current_time
            if token_end_time > seg_end:
                token_end_time = seg_end
                
            timestamps.append([current_time, token_end_time])
            current_time = token_end_time
            if not isChinese(tok):
                if tok not in ALL_PUNCTUATION: 
                    tok += " " 
            tokens.append(tok)
            
    return tokens, timestamps
def pack_with_peaks(
    paraformer_result: Union[List[Dict[str, Union[str, List[List[int]], List[str]]]], Dict[str, Union[str, List[List[int]], List[str]]]], 
    vad_output: List[List[List[int]]]
) -> Tuple[List[str], List[List[int]]]:
    """
    Pack ASR results using explicit peak timestamps provided by Paraformer, aligned with VAD segments.

    Args:
        paraformer_result: Paraformer output containing raw tokens and precise timestamps.
        vad_output: List of VAD segments with start and end times.

    Returns:
        Tuple[List[str], List[List[int]]]: A tuple containing a list of tokens and a list of aligned timestamp pairs.
    """
    tokens = []
    timestamps = []
    if not vad_output or not vad_output[0]: return ([], [])

    time_all = vad_output[0] 
    n_time = len(time_all)
    
    for index, item in tqdm(enumerate(paraformer_result),desc="Packing result:"):
        if index >= n_time:
            logger.warning(f"Warning: ASR result index {index} exceeds VAD segments count {n_time}. Skipping.")
            break
        if not isinstance(item, dict):
            continue 
            
        raw_tokens = item.get("raw_tokens", [])
        time_stamp = item.get("timestamp", [[0,0]])
        preds = item.get("preds","")

        if is_chinese_text(preds):
            current_tokens = raw_tokens
        else:
            current_tokens = [f"{i} " for i in preds.split(" ")]
        
        if not current_tokens:
            continue
        start, end = time_all[index]
        valid_ts_list = []
        for s, e in time_stamp:
            if isinstance(s, (int, float)) and isinstance(e, (int, float)):
                valid_ts_list.append([int(start + s), min(int(start + e), end)])
        n_tok = len(current_tokens)
        n_ts = len(valid_ts_list)
        
        if n_ts == 0:
            aligned_ts = [[start, end]] * n_tok
        elif n_ts == n_tok:
            aligned_ts = valid_ts_list
        elif n_ts < n_tok:
            aligned_ts = valid_ts_list + [valid_ts_list[-1]] * (n_tok - n_ts)
        else:
            aligned_ts = valid_ts_list[:n_tok]
            
        tokens.extend(current_tokens)
        timestamps.extend(aligned_ts)

    return tokens, timestamps

def tokenizer(text: str) -> List[str]:
    """
    Tokenize input text into a list of characters, words, and punctuation marks.
    Handles Chinese characters, English alphanumeric sequences, and punctuation.

    Args:
        text (str): The input text to tokenize.

    Returns:
        List[str]: A list of tokens.
    """
    tokens = []
    i = 0
    n = len(text)
    while i < n:
        char = text[i]
        if re.match(r'[a-zA-Z0-9]', char):
            start_idx = i
            while i < n and re.match(r'[a-zA-Z0-9]', text[i]):
                i += 1
            word = text[start_idx:i]
            tokens.append(word + " ")
        elif re.match(r'[\u4e00-\u9fff]', char):
            tokens.append(char)
            i += 1
        # 3. 处理标点
        elif char in ALL_PUNCTUATION:
            if tokens and tokens[-1] in ALL_PUNCTUATION:
                pass 
            else:
                tokens.append(char)
            i += 1
        # 4. 处理空格或其他忽略字符
        elif char.isspace():
            i += 1
        else:
            tokens.append(char)
            i += 1
    return tokens

def correct(pack_result: Tuple[List[str], List[List[int]]], tokenized_ct: List[str]) -> Tuple[List[str], List[List[int]]]:
    """
    Align the original ASR tokens and timestamps with the corrected text tokens from CT-Transformer.
    Groups tokens into sentences based on punctuation and aggregates their timestamps.

    Args:
        pack_result (Tuple[List[str], List[List[int]]]): Original tokens and timestamps from the packing step.
        tokenized_ct (List[str]): Tokenized corrected text from CT-Transformer.

    Returns:
        Tuple[List[str], List[List[int]]]: A tuple containing aligned sentence texts and their aggregated timestamp pairs.
    """
    orl_tks, ts = pack_result
    if not orl_tks or not ts:
        return [], []
    ct_tokens = list(tokenized_ct)
    if not ct_tokens:
        return [], []
        
    if ct_tokens[-1] not in ALL_PUNCTUATION:
        ct_tokens.append("。") 
    all_stc = []
    all_ts = []
    orl_idx = 0
    n_orl = len(orl_tks)
    start_idx = 0
    
    for tk in tqdm(ct_tokens,desc="Aligning... "):
        if tk in ALL_PUNCTUATION:
            if orl_idx > start_idx:
                end_idx = orl_idx
                if end_idx > n_orl:
                    end_idx = n_orl
                if start_idx >= end_idx:
                    continue
                sentence_text = "".join(orl_tks[start_idx:end_idx])
                if start_idx < n_orl and end_idx <= n_orl and start_idx < end_idx:
                    start_time = ts[start_idx][0]
                    end_time = ts[end_idx - 1][1]
                    all_stc.append(sentence_text.strip())
                    all_ts.append([start_time, end_time])
                start_idx = end_idx
        else:
            if orl_idx < n_orl:
                orl_idx += 1
            else:
                break
    return all_stc, all_ts