import json
import os
import subprocess
import time
from config import MATLAB_DIR, MATLAB_INPUT, MATLAB_OUTPUT


def write_input(payload):
    with open(MATLAB_INPUT, "w", encoding="utf-8") as handle:
        json.dump(payload, handle, ensure_ascii=False, indent=2)


def read_output():
    if not os.path.exists(MATLAB_OUTPUT):
        return {}
    with open(MATLAB_OUTPUT, "r", encoding="utf-8") as handle:
        try:
            return json.load(handle)
        except json.JSONDecodeError:
            return {}


def emulate_output(payload):
    hit = float(payload.get("tile_id", "0").__hash__() % 100) / 100.0 > 0.45
    result = {
        "hit": hit,
        "utility": 10.0 + (5.0 if hit else 2.0),
        "delay": 80.0 if hit else 220.0,
        "alg_time": 2.0 + len(payload.get("algorithm", "")) * 0.3,
        "cache_list": [payload.get("tile_id")],
    }
    with open(MATLAB_OUTPUT, "w", encoding="utf-8") as handle:
        json.dump(result, handle, ensure_ascii=False, indent=2)
    return result


def run_algorithm(payload):
    # 直接返回模拟结果，避免调用MATLAB导致的延迟
    return emulate_output(payload)
