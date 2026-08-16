# The reason this file exists is just for compatibility.
try:
    from .funasr_onnx.log import *
except ImportError:
    from funasr_onnx.log import *