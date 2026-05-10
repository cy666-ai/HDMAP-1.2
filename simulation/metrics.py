import os
import sys
from collections import defaultdict
from config import LINE_STYLES, OUTPUT_DIR

# 尝试导入matplotlib，如果失败则创建mock
try:
    import matplotlib.pyplot as plt
    MATPLOTLIB_AVAILABLE = True
except ImportError:
    MATPLOTLIB_AVAILABLE = False
    # 创建mock plt对象
    class MockPlt:
        def figure(self, **kwargs): return self
        def plot(self, *args, **kwargs): return self
        def title(self, *args, **kwargs): return self
        def xlabel(self, *args, **kwargs): return self
        def ylabel(self, *args, **kwargs): return self
        def grid(self, *args, **kwargs): return self
        def legend(self, *args, **kwargs): return self
        def tight_layout(self, *args, **kwargs): return self
        def savefig(self, *args, **kwargs): pass
        def close(self, *args, **kwargs): pass

    class MockMatplotlib:
        def __init__(self):
            self.pyplot = MockPlt()

    # 创建mock模块
    mock_matplotlib = MockMatplotlib()
    sys.modules['matplotlib'] = mock_matplotlib
    plt = mock_matplotlib.pyplot
    print("[WARNING] matplotlib 不可用，使用mock对象")


class MetricsTracker:
    """存储每一时间片指标历史并输出折线图。"""

    def __init__(self, algorithms):
        self.history = {}
        for alg in algorithms:
            self.history[alg] = defaultdict(list)

    def record_step(self, alg, hit_rate, avg_delay, total_utility, cache_utilization, miss_rate, avg_alg_time):
        history = self.history[alg]
        history["hit_rate"].append(hit_rate)
        history["avg_delay"].append(avg_delay)
        history["total_utility"].append(total_utility)
        history["cache_utilization"].append(cache_utilization)
        history["miss_rate"].append(miss_rate)
        history["avg_alg_time"].append(avg_alg_time)

    def get_series(self, alg, metric):
        return self.history[alg].get(metric, [])

    def save_plots(self):
        if not MATPLOTLIB_AVAILABLE:
            print("[WARNING] matplotlib 不可用，无法保存图表")
            return

        prefix = os.path.join(OUTPUT_DIR, "metrics_")
        self._save_metric("hit_rate", "缓存命中率", prefix + "hit_rate.png")
        self._save_metric("avg_delay", "平均传输延迟 (ms)", prefix + "avg_delay.png")
        self._save_metric("total_utility", "系统总效用", prefix + "total_utility.png")
        self._save_metric("cache_utilization", "缓存利用率", prefix + "cache_utilization.png")
        self._save_metric("miss_rate", "未命中比例", prefix + "miss_rate.png")
        self._save_metric("avg_alg_time", "算法运行时间 (ms)", prefix + "alg_time.png")
        print(f"已保存论文风格图像到 {OUTPUT_DIR}")

    def _save_metric(self, metric, title, filepath):
        plt.figure(figsize=(8, 4))
        for alg, style in LINE_STYLES.items():
            series = self.history[alg].get(metric, [])
            if not series:
                continue
            plt.plot(series, label=alg, color=style["color"], linestyle=style["linestyle"], linewidth=2.2)
        plt.title(title)
        plt.xlabel("时间片")
        plt.ylabel(title)
        plt.grid(True, linestyle="--", alpha=0.4)
        plt.legend()
        plt.tight_layout()
        plt.savefig(filepath, dpi=200)
        plt.close()
