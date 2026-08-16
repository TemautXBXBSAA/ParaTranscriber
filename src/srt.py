from typing import Union,List,Dict,Tuple

SRT_FORMAT = "{}\n{} --> {}\n{}\n\n"
def ms_to_time_string(ms: int) -> str:
    hours = ms // 3600000
    remaining = ms % 3600000
    minutes = remaining // 60000
    remaining = remaining % 60000
    seconds = remaining // 1000
    milliseconds = remaining % 1000
    return f"{hours:02d}:{minutes:02d}:{seconds:02d},{milliseconds:03d}"

def format_srt(index: int, start: int, end: int, sentence: str):
    return SRT_FORMAT.format(index,ms_to_time_string(start),ms_to_time_string(end),sentence)

def srt_generate(correct_result:Tuple[List[str], List[List[int]]]) -> str:
    '''Only support one audio.'''
    sentences = correct_result[0]
    timestamps = correct_result[1]
    index = 0
    output_string = ""
    for sentence, timestamp in zip(sentences, timestamps):
        start,end = timestamp
        index += 1
        output_string += format_srt(index,start,end,sentence)
    return output_string