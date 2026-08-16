#!/usr/bin/env python3
# -*- coding: UTF-8 -*-

import os,sys,ctypes
import glob
from src.asr_process import asr_process
from src.utils import set_priority
try:
	from src.model_cfg import *
except:
	print("Unable to find 'model_cfg'")

	ASR = r".\model\speech_paraformer_asr_nat-zh-cn-16k-common-vocab8358-onnx"
	CTC = r".\model\sherpa-onnx-punct-ct-transformer-zh-en-vocab272727-2024-04-12-int8"
	VAD = r".\model\speech_fsmn_vad_zh-cn-16k-common-onnx"


def get_audio_files(directory="."):
    audio_extensions = ['*.mp3', '*.wav', '*.flac', '*.m4a', '*.aac', '*.wma', '*.ogg', "*.mp4"]
    audio_files = []
    for ext in audio_extensions:
        audio_files.extend(glob.glob(os.path.join(directory, ext)))
        # 也检查大写扩展名
        audio_files.extend(glob.glob(os.path.join(directory, ext.upper())))
    
    # 去重并排序
    audio_files = sorted(list(set(audio_files)))
    return audio_files

def print_menu():
    print("=" * 50)
    print("       ASR")
    print("=" * 50)
    print("功能说明:")
    print("1. 音频转文字 (直接输出文本)")
    print("2. 生成字幕文件 (.srt)")
    print("-" * 50)
    print("操作指南:")
    print("- 输入文件编号或文件名进行选择")
    print("- 默认执行: 音频转文字并打印")
    print("- 输入 'srt <编号/文件名>': 生成对应的 .srt 字幕文件")
    print("- 输入 'exit' 或 'quit': 退出程序")
    print("=" * 50)

def main():
    Use_GPU = False
    device = 0 if Use_GPU else -1

    asr = asr_process(ASR, CTC, VAD, device_id=device)
    
    while True:
        print_menu()
        
        # 获取当前目录下的音频文件
        audio_files = get_audio_files(".")
        
        if not audio_files:
            print("当前目录下未找到音频文件 (支持 mp3, wav, flac, m4a, aac, wma, ogg, mp4)。")
            input("按回车键刷新...")
            continue
            
        print("发现以下音频文件:")
        file_map = {} # 映射编号/文件名到实际路径
        for idx, filepath in enumerate(audio_files, 1):
            filename = os.path.basename(filepath)
            file_map[str(idx)] = filepath
            file_map[filename] = filepath
            print(f"[{idx}] {filename}")
        
        print("-" * 50)
        user_input = input("请输入编号、文件名或命令 (例如: 1, test.mp3, srt 1, exit): ").strip()
        
        if not user_input:
            continue
            
        if user_input.lower() in ['exit', 'quit']:
            print("程序已退出。")
            break
            
        target_file = None
        mode = "text" # 默认模式: 仅文本
        
        # 解析命令
        if user_input.lower().startswith('srt'):
            mode = "srt"
            parts = user_input.split(None, 1)
            if len(parts) > 1:
                query = parts[1].strip()
            else:
                print("错误: srt 命令后需要指定文件编号或名称。")
                continue
        else:
            query = user_input
            
        # 查找文件
        if query in file_map:
            target_file = file_map[query]
        else:
            print(f"未找到匹配的文件: {query}")
            continue
            
        print(f"正在处理: {os.path.basename(target_file)} ...")
        
        try:
            base_name = os.path.splitext(target_file)[0]
            if mode == "text":
                result = asr(target_file)
                print("\n--- 识别结果 ---")
                print(result["result"])
                txt_path = base_name + ".txt"
                with open(txt_path, "w", encoding="utf-8") as f:
                    f.write(result["result"])
                print("--- 结束 ---\n")
                
            elif mode == "srt":
                asr_result = asr.run(target_file)
                srt_path = base_name + ".srt"
                
                srt_content = asr.srt_genaration(asr_result["result"],asr_result["packed_cache"])
                
                with open(srt_path, "w", encoding="utf-8") as f:
                    f.write(srt_content)
                    
                print(f"\n字幕文件已生成: {srt_path}\n")
                    
        except Exception as e:
            print(f"处理文件时发生错误: {e}")
            
        input("按回车键继续...")

if __name__ == "__main__":
    set_priority()
    main()