from typing import Union,List,Dict,Tuple,Any
import os,sys,re
import ctypes
try:
    from .log import Logger,WARNING
except ImportError:
    from log import Logger,WARNING

current_path = os.getcwd()
logger = Logger("Utils",os.path.join(current_path,"log/utils.log"))
logger.setLevel(WARNING)
logger.info("Utils module loaded.")

def isChinese(ch: str):
    if "\u4e00" <= ch <= "\u9fff" or "\u0030" <= ch <= "\u0039":
        return True
    return False

def isAllAlpha(word: Union[List[Any], str]):
    word_lists = []
    for i in word:
        cur = i.replace(" ", "")
        cur = cur.replace("</s>", "")
        cur = cur.replace("<s>", "")
        word_lists.append(cur)

    if len(word_lists) == 0:
        return False

    for ch in word_lists:
        if ch.isalpha() is False and ch != "'":
            return False
        elif ch.isalpha() is True and isChinese(ch) is True:
            return False

    return True

def is_chinese_text(text: str) -> bool:
    chinese_chars = len(re.findall(r'[\u4e00-\u9fff]', text))
    total_chars = len(text.replace(' ', ''))
    if total_chars == 0:
        return False
    return chinese_chars / total_chars > 0.5

def isAllChinese(word: Union[List[Any], str]):
    word_lists = []
    for i in word:
        cur = i.replace(" ", "")
        cur = cur.replace("</s>", "")
        cur = cur.replace("<s>", "")
        word_lists.append(cur)

    if len(word_lists) == 0:
        return False

    for ch in word_lists:
        if isChinese(ch) is False:
            return False
    return True

def set_priority() -> None:
    try:
        if sys.platform == 'win32':
            ctypes.windll.kernel32.SetPriorityClass(ctypes.windll.kernel32.GetCurrentProcess(), 0x00000080)
        else:
            try:
                os.nice(-20)
            except OSError:
                print("Warning: Could not set nice value to -20. Root privileges may be required.")
    except Exception as e:
        print(f"Warning: Failed to set process priority: {e}")

def savecache(stringable:Any,cache_file:str):
    with open(cache_file,"w") as f:
        f.write(repr(stringable))
def loadcache(cache_file:str):
    with open(cache_file,"r") as f:
        return eval(f.read())


def is_us_peaks(asr_output: List[Dict[str,List]]) -> bool:
    dict0 = asr_output[0]
    if "timestamp" in dict0.keys():
        return True
    else:
        return False

