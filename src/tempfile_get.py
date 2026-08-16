import tempfile, atexit, shutil, os
try:
    from .log import Logger,INFO
except ImportError:
    from log import Logger,INFO

current_path = os.getcwd()
logger = Logger("tempfile_get",os.path.join(current_path,"log/tempfile_get.log"))
logger.setLevel(INFO)
logger.info("tempfile_get module loaded.")


_DEFAULT_CACHE_DIR = tempfile.mkdtemp(prefix="funasr_cache_")
CACHE_DIR = _DEFAULT_CACHE_DIR

def _cleanup_cache():
    global CACHE_DIR, _DEFAULT_CACHE_DIR
    if CACHE_DIR == _DEFAULT_CACHE_DIR and os.path.exists(CACHE_DIR):
        try:
            shutil.rmtree(CACHE_DIR)
        except Exception as e:
            logger.warning(f"Warning: Failed to clean up cache directory {CACHE_DIR}: {e}")

def set_cache_folder(cache_folder: str) -> None:
    global CACHE_DIR, _DEFAULT_CACHE_DIR
    if CACHE_DIR == _DEFAULT_CACHE_DIR and os.path.exists(CACHE_DIR):
        try:
            shutil.rmtree(CACHE_DIR)
        except Exception as e:
            logger.warning(f"Warning: Failed to remove default cache directory {CACHE_DIR}: {e}")
    CACHE_DIR = cache_folder
    _DEFAULT_CACHE_DIR = cache_folder

def get_cache_dir() -> str:
    return CACHE_DIR

atexit.register(_cleanup_cache)
logger.info(f"Cache directory:{CACHE_DIR}")