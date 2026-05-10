import os

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
MAP_DIR = os.path.join(BASE_DIR, "map")
MATLAB_DIR = os.path.join(BASE_DIR, "matlab")
METRICS_DIR = os.path.join(BASE_DIR, "metrics")
OUTPUT_DIR = os.path.join(BASE_DIR, "output")
MAP_PATH = os.path.join(MAP_DIR, "njupt_sanpailu_road.graphml")
MATLAB_INPUT = os.path.join(MATLAB_DIR, "input.json")
MATLAB_OUTPUT = os.path.join(MATLAB_DIR, "output.json")

OSM_BBOX = {
    "north": 32.0966,
    "south": 32.0728,
    "east": 118.7797,
    "west": 118.7477,
}

NUM_VEHICLES = 30
MAX_TIME_STEPS = 60
VEHICLE_SPEED_RANGE = (20, 35)  # km/h
RSU_INTERVAL_METERS = 500
RSU_RADIUS = 200
RSU_CACHE_CAPACITY = 12
TIME_STEP_SECONDS = 5
ALGORITHM_ORDER = ["HLR-Cache"]
LINE_STYLES = {
    "HLR-Cache": {"color": "#1f77b4", "linestyle": "-"},
}

# 车辆转弯意图概率（左转、直行、右转），三者之和必须为1
TURN_LEFT_PROB = 0.3
TURN_STRAIGHT_PROB = 0.5
TURN_RIGHT_PROB = 0.2

# 确保概率之和为1
_prob_sum = TURN_LEFT_PROB + TURN_STRAIGHT_PROB + TURN_RIGHT_PROB
if abs(_prob_sum - 1.0) > 1e-9:
    if _prob_sum == 0:
        # 如果全部为零，则使用默认均匀分布
        TURN_LEFT_PROB = TURN_STRAIGHT_PROB = TURN_RIGHT_PROB = 1.0 / 3.0
    else:
        # 归一化
        TURN_LEFT_PROB /= _prob_sum
        TURN_STRAIGHT_PROB /= _prob_sum
        TURN_RIGHT_PROB /= _prob_sum

PLOT_STYLE = {
    "road_color": "#444444",
    "vehicle_color": "#1E90FF",
    "rsu_color": "#FF8C00",
    "range_color": "#FFFFFF33",  # 白色带20%透明度
    "hit_line": "#32CD32",
    "miss_line": "#DC143C",
}

os.makedirs(MAP_DIR, exist_ok=True)
os.makedirs(MATLAB_DIR, exist_ok=True)
os.makedirs(METRICS_DIR, exist_ok=True)
os.makedirs(OUTPUT_DIR, exist_ok=True)
