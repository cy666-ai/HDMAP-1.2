import sys
import io
import time

# 解决Windows控制台输出乱码
if sys.stdout.encoding != 'utf-8':
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')

# 检查matplotlib是否可用
try:
    import matplotlib
    # 确保使用交互式后端
    matplotlib.use('TkAgg')  # 或 'Qt5Agg', 'QtAgg', 'WXAgg'
    import matplotlib.pyplot as plt
    from matplotlib.widgets import Button
    from matplotlib.patches import Circle
    MATPLOTLIB_AVAILABLE = True
    # 使用默认样式，确保背景为白色
    plt.style.use('default')
except ImportError as e:
    print("错误: matplotlib 库未安装，无法启动图形界面")
    print("请安装 matplotlib: pip install matplotlib")
    print("或在虚拟环境中安装: .venv\\Scripts\\pip install matplotlib")
    sys.exit(1)

from simulator import SimulationEngine
from simulator.meter_coord_transform import MetersCoordinateTransformer
import config
from config import PLOT_STYLE, LINE_STYLES

# 设置中文字体，解决乱码问题
plt.rcParams['font.sans-serif'] = ['SimHei', 'Microsoft YaHei', 'DejaVu Sans']
plt.rcParams['axes.unicode_minus'] = False


def main():
    print("=" * 60)
    print("南京鼓楼区车辆移动与RSU缓存仿真")
    print("=" * 60)

    # 检查 matplotlib 后端
    import matplotlib
    backend = matplotlib.get_backend()
    print(f"[DEBUG] Matplotlib 后端: {backend}")
    print(f"[DEBUG] Matplotlib 版本: {matplotlib.__version__}")

    print("[DEBUG] 初始化仿真引擎...")
    engine = SimulationEngine()
    print(f"[DEBUG] 仿真引擎初始化完成: {len(engine.vehicles)} 辆车, {len(engine.rsus)} 个RSU")

    # 创建坐标转换器（经纬度到米）
    print("[DEBUG] 创建坐标转换器...")
    coord_transformer = MetersCoordinateTransformer.from_graph(engine.graph)
    print(f"[DEBUG] 坐标转换器创建完成，中心点: ({coord_transformer.center_lon:.6f}, {coord_transformer.center_lat:.6f})")
    print("[DEBUG] 启动图形界面...")
    fig = plt.figure(figsize=(16, 9), facecolor="white")
    fig.suptitle("南京鼓楼区车辆移动与RSU缓存仿真", fontsize=16)

    ax_map = fig.add_axes([0.03, 0.13, 0.55, 0.82], facecolor="white")
    # 确保坐标轴补丁也是白色
    ax_map.set_facecolor("white")
    ax_map.patch.set_facecolor("white")
    ax_map.patch.set_alpha(1.0)
    # 设置坐标轴边框颜色
    for spine in ax_map.spines.values():
        spine.set_color("black")
        spine.set_linewidth(0.5)
    # 调整图表布局，避免文字重叠
    # 重新分配垂直间距，使图表间距更均匀
    ax_plot1 = fig.add_axes([0.60, 0.8, 0.37, 0.12], facecolor="white")  # 顶部图表
    ax_plot2 = fig.add_axes([0.60, 0.6, 0.37, 0.12], facecolor="white")  # 下移，增加与上图间距
    ax_plot3 = fig.add_axes([0.60, 0.40, 0.37, 0.12], facecolor="white")  # 下移，增加与上图间距
    # 底部两个小图，调整垂直位置以增加与上下图的间距
    # 增加两个小图之间的左右间距
    ax_plot4 = fig.add_axes([0.60, 0.27, 0.16, 0.09], facecolor="white")  # 上移，减小高度，增加右间距
    ax_plot5 = fig.add_axes([0.80, 0.27, 0.16, 0.09], facecolor="white")  # 上移，减小高度，增加左间距
    ax_plot6 = fig.add_axes([0.60, 0.14, 0.37, 0.09], facecolor="white")  # 上移，减小高度

    ax_button_start = fig.add_axes([0.03, 0.03, 0.10, 0.06], facecolor="#f0f0f0")
    ax_button_pause = fig.add_axes([0.14, 0.03, 0.10, 0.06], facecolor="#f0f0f0")
    ax_button_save = fig.add_axes([0.25, 0.03, 0.10, 0.06], facecolor="#f0f0f0")
    ax_button_restart = fig.add_axes([0.36, 0.03, 0.10, 0.06], facecolor="#f0f0f0")
    ax_button_exit = fig.add_axes([0.47, 0.03, 0.10, 0.06], facecolor="#f0f0f0")

    map_edges = engine.edge_geometries
    all_x_meters = []
    all_y_meters = []
    for segment in map_edges:
        # 获取经纬度坐标
        lon_coords, lat_coords = segment.xy
        # 转换为米坐标
        x_meters = []
        y_meters = []
        for lon, lat in zip(lon_coords, lat_coords):
            x, y = coord_transformer.lonlat_to_meters(lon, lat)
            x_meters.append(x)
            y_meters.append(y)
        # 绘制道路（米坐标）
        ax_map.plot(x_meters, y_meters, color=PLOT_STYLE["road_color"], linewidth=0.8)
        all_x_meters.extend(x_meters)
        all_y_meters.extend(y_meters)

    # 根据地图边缘设置坐标轴范围（米）
    if all_x_meters and all_y_meters:
        x_margin = (max(all_x_meters) - min(all_x_meters)) * 0.05
        y_margin = (max(all_y_meters) - min(all_y_meters)) * 0.05
        ax_map.set_xlim(min(all_x_meters) - x_margin, max(all_x_meters) + x_margin)
        ax_map.set_ylim(min(all_y_meters) - y_margin, max(all_y_meters) + y_margin)

    # 绘制RSU（转换为米坐标）
    rsu_positions_meters = []
    for rsu in engine.rsus:
        x_m, y_m = coord_transformer.lonlat_to_meters(rsu.x, rsu.y)
        rsu_positions_meters.append((x_m, y_m))

    if rsu_positions_meters:
        xs_m, ys_m = zip(*rsu_positions_meters)
    else:
        xs_m, ys_m = [], []
    ax_map.scatter(xs_m, ys_m, c=PLOT_STYLE["rsu_color"], marker="^", s=80, zorder=3, label="RSU", edgecolors="black", linewidths=0.5)

    # 绘制RSU覆盖范围圈（米坐标）
    for x_lon, y_lat, radius_meters in engine.get_state()["rsus"]:
        x_m, y_m = coord_transformer.lonlat_to_meters(x_lon, y_lat)
        # 半径已经是米单位，直接使用
        circle = Circle((x_m, y_m), radius_meters, facecolor=PLOT_STYLE["range_color"], edgecolor="none", zorder=1)
        ax_map.add_patch(circle)

    # 设置地图坐标轴范围，确保地图完全显示（已通过set_xlim/set_ylim设置）
    # ax_map.relim()
    # ax_map.autoscale_view()

    vehicle_scatter = ax_map.scatter([], [], c=PLOT_STYLE["vehicle_color"], s=30, zorder=5, label="车辆")
    # 调整文本位置，避免与图例重叠
    time_text = ax_map.text(0.02, 0.95, "时间片: 0", transform=ax_map.transAxes, fontsize=10, verticalalignment="top",
                          bbox=dict(boxstyle="round,pad=0.3", facecolor="white", alpha=0.8, edgecolor="gray"))
    status_text = ax_map.text(0.02, 0.90, "状态: 暂停", transform=ax_map.transAxes, fontsize=10, verticalalignment="top", color="red",
                            bbox=dict(boxstyle="round,pad=0.3", facecolor="white", alpha=0.8, edgecolor="gray"))

    lines = {"hit_rate": [], "avg_delay": [], "total_utility": [], "cache_utilization": [], "miss_rate": [], "avg_alg_time": []}
    plot_axes = {
        "hit_rate": ax_plot1,
        "avg_delay": ax_plot2,
        "total_utility": ax_plot3,
        "cache_utilization": ax_plot4,
        "miss_rate": ax_plot5,
        "avg_alg_time": ax_plot6,
    }
    titles = {
        "hit_rate": "缓存命中率",
        "avg_delay": "平均传输延迟 (ms)",
        "total_utility": "系统总效用",
        "cache_utilization": "缓存利用率",
        "miss_rate": "未命中比例",
        "avg_alg_time": "算法运行时间 (ms)",
    }

    # 为每个图表分配不同的图例位置以避免重叠
    # 根据图表大小和形状选择合适的位置
    legend_positions = {
        "hit_rate": "upper right",      # 右上，标题下方
        "avg_delay": "lower left",      # 左下
        "total_utility": "upper left",  # 左上
        "cache_utilization": "center right",  # 右侧居中
        "miss_rate": "center left",     # 左侧居中
        "avg_alg_time": "lower right",  # 右下
    }

    for metric, axis in plot_axes.items():
        axis.set_facecolor("white")
        axis.grid(True, linestyle="--", alpha=0.4)
        axis.set_title(titles[metric], fontsize=9, pad=12)  # 减小字体，增加标题与坐标轴的间距
        axis.set_xlabel("时间片", fontsize=7, labelpad=6)   # 减小字体，增加标签与坐标轴的间距
        axis.set_ylabel(titles[metric], fontsize=7, labelpad=6)
        for alg, style in LINE_STYLES.items():
            line, = axis.plot([], [], label=alg, color=style["color"], linestyle=style["linestyle"], linewidth=2.0)
            lines[metric].append(line)
        # 设置图例，调整边框和间距
        legend = axis.legend(fontsize=6, loc=legend_positions.get(metric, "upper right"),
                           framealpha=0.8, fancybox=True, borderpad=0.8, labelspacing=0.3, handlelength=1.5)
        # 调整图例与图表内容的间距
        legend.get_frame().set_linewidth(0.5)
        # 调整刻度标签，避免重叠
        axis.tick_params(axis='both', which='major', labelsize=6)
        axis.tick_params(axis='both', which='minor', labelsize=5)

    connection_artists = []

    def update_plots():
        for metric, axis in plot_axes.items():
            for line_index, alg in enumerate(LINE_STYLES.keys()):
                series = engine.metrics.history[alg].get(metric, [])
                lines[metric][line_index].set_data(range(1, len(series) + 1), series)
            axis.relim()
            axis.autoscale_view()

    refresh_counter = 0
    def refresh_frame(event=None):
        nonlocal refresh_counter
        refresh_counter += 1
        print(f"[DEBUG] refresh_frame 调用 #{refresh_counter}, engine.running = {engine.running}")

        if not engine.running:
            print(f"[DEBUG] 仿真暂停，跳过更新")
            return
        try:
            active = engine.step()
            print(f"[DEBUG] engine.step() 返回 active={active}, 当前步数: {engine.step_index}")
            if not active:
                print(f"[DEBUG] 仿真结束，已达到最大时间步")
                engine.running = False
                return
        except Exception as e:
            print(f"[ERROR] engine.step() 出错: {e}")
            import traceback
            traceback.print_exc()
            engine.running = False
            return

        state = engine.get_state()
        # 收集车辆位置和状态颜色（转换为米坐标）
        positions = []
        colors = []
        for vehicle in engine.vehicles:
            if vehicle.x is not None and vehicle.y is not None:
                # 将经纬度转换为米坐标
                x_m, y_m = coord_transformer.lonlat_to_meters(vehicle.x, vehicle.y)
                positions.append((x_m, y_m))
                # 根据需求文档设置车辆颜色
                # 红色 = 请求地图瓦片；黄色 = 即将转向；绿色 = 正常行驶
                if hasattr(vehicle, 'is_requesting_tile') and vehicle.is_requesting_tile:
                    colors.append("#FF0000")  # 红色 - 正在请求瓦片
                elif vehicle.next_turn == 0:
                    colors.append("#00FF00")  # 绿色 - 直行
                else:
                    colors.append("#FFFF00")  # 黄色 - 即将转向

        if positions:
            vehicle_scatter.set_offsets(positions)
            if colors:
                # vehicle_scatter.set_array(colors)  # 设置颜色数组
                vehicle_scatter.set_color(colors)  # 使用set_color设置颜色列表
        else:
            vehicle_scatter.set_offsets([])

        # 调试信息
        print(f"[GUI] 车辆位置数: {len(positions)}, 颜色数: {len(colors)}")
        if positions:
            print(f"[GUI] 第一个车辆位置 (米): ({positions[0][0]:.2f}, {positions[0][1]:.2f})")
        time_text.set_text(f"时间片: {state['step']}")
        # 更新状态显示
        status_text.set_text(f"状态: {'运行中' if engine.running else '暂停'}")
        status_text.set_color("green" if engine.running else "red")

        for artist in connection_artists:
            try:
                artist.remove()
            except Exception:
                pass
        connection_artists.clear()
        for connection in state["connections"]:
            px, py = connection["vehicle"].current_position()
            rx, ry = connection["rsu"].x, connection["rsu"].y
            color = PLOT_STYLE["hit_line"] if connection["hit"] else PLOT_STYLE["miss_line"]
            line, = ax_map.plot([px, rx], [py, ry], color=color, linewidth=1.2, alpha=0.9, zorder=4)
            connection_artists.append(line)
        update_plots()
        # 强制重绘
        fig.canvas.draw()

    def on_start(event):
        print("[DEBUG] 开始按钮被点击 - 开始仿真")
        engine.running = True
        # 更新状态显示
        status_text.set_text("状态: 运行中")
        status_text.set_color("green")
        # 更新按钮文本提供视觉反馈
        buttons['start'].label.set_text("▶ 运行中")
        # 立即触发一次更新，避免等待定时器
        refresh_frame()
        # 强制重绘
        fig.canvas.draw_idle()

    def on_pause(event):
        print("[DEBUG] 暂停按钮被点击 - 暂停仿真")
        engine.running = False
        # 更新状态显示
        status_text.set_text("状态: 暂停")
        status_text.set_color("red")
        # 更新按钮文本提供视觉反馈
        if 'buttons' in globals():
            buttons['start'].label.set_text("▶ 开始")
        # 强制重绘
        fig.canvas.draw_idle()

    def on_save(event):
        print("[DEBUG] 保存按钮被点击")
        try:
            engine.metrics.save_plots()
            print("[DEBUG] 图表保存成功")
        except Exception as e:
            print(f"[ERROR] 保存图表时出错: {e}")

    def on_exit(event):
        print("[DEBUG] 退出按钮被点击")
        # 停止定时器
        timer.stop()
        # 关闭所有图形窗口
        plt.close('all')

    def on_restart(event):
        print("[DEBUG] 调整参数按钮被点击 - 打开参数调整对话框")

        # 声明nonlocal变量
        nonlocal engine, coord_transformer, vehicle_scatter, lines, connection_artists

        # 停止当前仿真
        engine.running = False

        # 更新状态显示
        status_text.set_text("状态: 参数调整中...")
        status_text.set_color("orange")
        fig.canvas.draw_idle()

        # 显示参数调整说明
        print("=" * 60)
        print("参数调整")
        print("=" * 60)
        print("当前参数:")
        print(f"  车辆数量: {config.NUM_VEHICLES}")
        print(f"  最大时间步: {config.MAX_TIME_STEPS}")
        print(f"  车辆速度范围: {config.VEHICLE_SPEED_RANGE[0]}-{config.VEHICLE_SPEED_RANGE[1]} km/h")
        print(f"  RSU间隔: {config.RSU_INTERVAL_METERS} 米")
        print(f"  RSU半径: {config.RSU_RADIUS} 米")
        print(f"  RSU缓存容量: {config.RSU_CACHE_CAPACITY}")
        print(f"  时间步长: {config.TIME_STEP_SECONDS} 秒")
        print("=" * 60)

        # 简单的参数调整 - 这里使用控制台输入，后续可升级为GUI对话框
        try:
            # 使用简单的输入循环
            while True:
                print("\n请选择要调整的参数:")
                print("  1. 车辆数量 (当前: {})".format(config.NUM_VEHICLES))
                print("  2. 最大时间步 (当前: {})".format(config.MAX_TIME_STEPS))
                print("  3. 车辆速度范围 (当前: {}-{} km/h)".format(
                    config.VEHICLE_SPEED_RANGE[0], config.VEHICLE_SPEED_RANGE[1]))
                print("  4. RSU间隔 (当前: {} 米)".format(config.RSU_INTERVAL_METERS))
                print("  5. RSU半径 (当前: {} 米)".format(config.RSU_RADIUS))
                print("  6. RSU缓存容量 (当前: {})".format(config.RSU_CACHE_CAPACITY))
                print("  7. 时间步长 (当前: {} 秒)".format(config.TIME_STEP_SECONDS))
                print("  8. 转弯概率（左转、直行、右转） (当前: {:.2f},{:.2f},{:.2f})".format(config.TURN_LEFT_PROB, config.TURN_STRAIGHT_PROB, config.TURN_RIGHT_PROB))
                print("  9. 完成参数调整，开始重新仿真")
                print("  10. 取消参数调整，继续当前仿真")

                choice = input("\n请输入选项 (1-10): ").strip()

                if choice == '1':
                    try:
                        new_value = int(input(f"请输入新的车辆数量 (当前: {config.NUM_VEHICLES}): "))
                        if 1 <= new_value <= 100:
                            config.NUM_VEHICLES = new_value
                            print(f"车辆数量已更新为: {config.NUM_VEHICLES}")
                        else:
                            print("错误: 车辆数量必须在1-100之间")
                    except ValueError:
                        print("错误: 请输入有效的整数")

                elif choice == '2':
                    try:
                        new_value = int(input(f"请输入新的最大时间步 (当前: {config.MAX_TIME_STEPS}): "))
                        if 1 <= new_value <= 1000:
                            config.MAX_TIME_STEPS = new_value
                            print(f"最大时间步已更新为: {config.MAX_TIME_STEPS}")
                        else:
                            print("错误: 最大时间步必须在1-1000之间")
                    except ValueError:
                        print("错误: 请输入有效的整数")

                elif choice == '3':
                    try:
                        min_speed = float(input(f"请输入最小速度 (当前: {config.VEHICLE_SPEED_RANGE[0]} km/h): "))
                        max_speed = float(input(f"请输入最大速度 (当前: {config.VEHICLE_SPEED_RANGE[1]} km/h): "))
                        if 0 < min_speed <= max_speed <= 200:
                            config.VEHICLE_SPEED_RANGE = (min_speed, max_speed)
                            print(f"速度范围已更新为: {config.VEHICLE_SPEED_RANGE[0]}-{config.VEHICLE_SPEED_RANGE[1]} km/h")
                        else:
                            print("错误: 速度范围无效，最小速度>0，最大速度≤200 km/h")
                    except ValueError:
                        print("错误: 请输入有效的数字")

                elif choice == '4':
                    try:
                        new_value = int(input(f"请输入新的RSU间隔 (当前: {config.RSU_INTERVAL_METERS} 米): "))
                        if 10 <= new_value <= 1000:
                            config.RSU_INTERVAL_METERS = new_value
                            print(f"RSU间隔已更新为: {config.RSU_INTERVAL_METERS} 米")
                        else:
                            print("错误: RSU间隔必须在10-1000米之间")
                    except ValueError:
                        print("错误: 请输入有效的整数")

                elif choice == '5':
                    try:
                        new_value = int(input(f"请输入新的RSU半径 (当前: {config.RSU_RADIUS} 米): "))
                        if 10 <= new_value <= 1000:
                            config.RSU_RADIUS = new_value
                            print(f"RSU半径已更新为: {config.RSU_RADIUS} 米")
                        else:
                            print("错误: RSU半径必须在10-1000米之间")
                    except ValueError:
                        print("错误: 请输入有效的整数")

                elif choice == '6':
                    try:
                        new_value = int(input(f"请输入新的RSU缓存容量 (当前: {config.RSU_CACHE_CAPACITY}): "))
                        if 1 <= new_value <= 100:
                            config.RSU_CACHE_CAPACITY = new_value
                            print(f"RSU缓存容量已更新为: {config.RSU_CACHE_CAPACITY}")
                        else:
                            print("错误: RSU缓存容量必须在1-100之间")
                    except ValueError:
                        print("错误: 请输入有效的整数")

                elif choice == '7':
                    try:
                        new_value = float(input(f"请输入新的时间步长 (当前: {config.TIME_STEP_SECONDS} 秒): "))
                        if 0.1 <= new_value <= 60:
                            config.TIME_STEP_SECONDS = new_value
                            print(f"时间步长已更新为: {config.TIME_STEP_SECONDS} 秒")
                        else:
                            print("错误: 时间步长必须在0.1-60秒之间")
                    except ValueError:
                        print("错误: 请输入有效的数字")

                elif choice == '8':
                    try:
                        print("当前转弯概率: 左转={:.2f}, 直行={:.2f}, 右转={:.2f}".format(
                            config.TURN_LEFT_PROB, config.TURN_STRAIGHT_PROB, config.TURN_RIGHT_PROB))
                        left = float(input("请输入左转概率 (0-1): "))
                        straight = float(input("请输入直行概率 (0-1): "))
                        right = float(input("请输入右转概率 (0-1): "))
                        if left >= 0 and straight >= 0 and right >= 0:
                            total = left + straight + right
                            if total == 0:
                                print("错误: 概率之和不能为零")
                            else:
                                # 归一化
                                config.TURN_LEFT_PROB = left / total
                                config.TURN_STRAIGHT_PROB = straight / total
                                config.TURN_RIGHT_PROB = right / total
                                print("转弯概率已更新为: 左转={:.2f}, 直行={:.2f}, 右转={:.2f}".format(
                                    config.TURN_LEFT_PROB, config.TURN_STRAIGHT_PROB, config.TURN_RIGHT_PROB))
                        else:
                            print("错误: 概率必须为非负数")
                    except ValueError:
                        print("错误: 请输入有效的数字")

                elif choice == '9':
                    print("完成参数调整，开始重新仿真...")
                    break

                elif choice == '10':
                    print("取消参数调整，恢复当前仿真...")
                    status_text.set_text("状态: 暂停")
                    status_text.set_color("red")
                    fig.canvas.draw_idle()
                    return

                else:
                    print("错误: 请输入1-10之间的选项")

        except Exception as e:
            print(f"参数调整过程中出现错误: {e}")
            print("将使用默认参数继续...")

        # 更新状态显示
        status_text.set_text("状态: 重新初始化...")
        status_text.set_color("orange")
        fig.canvas.draw_idle()

        # 延迟一点让用户看到状态变化
        time.sleep(0.5)

        # 重新初始化仿真引擎
        print("[DEBUG] 重新初始化仿真引擎...")

        # 创建新的仿真引擎（将使用更新后的config参数）
        engine = SimulationEngine()
        print(f"[DEBUG] 仿真引擎重新初始化完成: {len(engine.vehicles)} 辆车, {len(engine.rsus)} 个RSU")
        print(f"[DEBUG] 使用参数: 车辆={config.NUM_VEHICLES}, RSU间隔={config.RSU_INTERVAL_METERS}m, "
              f"RSU半径={config.RSU_RADIUS}m, 缓存容量={config.RSU_CACHE_CAPACITY}")

        # 创建新的坐标转换器
        coord_transformer = MetersCoordinateTransformer.from_graph(engine.graph)
        print(f"[DEBUG] 坐标转换器重新创建完成，中心点: ({coord_transformer.center_lon:.6f}, {coord_transformer.center_lat:.6f})")

        # 重置车辆散点图
        vehicle_scatter.set_offsets([])

        # 清除连接线
        for artist in connection_artists:
            try:
                artist.remove()
            except Exception:
                pass
        connection_artists.clear()

        # 重置所有图表数据
        for metric in lines:
            for line in lines[metric]:
                line.set_data([], [])

        # 重置时间显示
        time_text.set_text("时间片: 0")
        status_text.set_text("状态: 暂停")
        status_text.set_color("red")

        # 更新按钮文本
        buttons['start'].label.set_text("▶ 开始")

        # 强制重绘
        fig.canvas.draw_idle()

        print("[DEBUG] 参数调整功能完成，仿真已重置")
        print("=" * 60)

    # 创建按钮并存储引用
    buttons = {}
    buttons['start'] = Button(ax_button_start, "开始", color="#66c2ff", hovercolor="#4da6ff")
    buttons['pause'] = Button(ax_button_pause, "暂停", color="#ff9999", hovercolor="#ff7f7f")
    buttons['save'] = Button(ax_button_save, "保存图表", color="#99ff99", hovercolor="#77ff77")
    buttons['restart'] = Button(ax_button_restart, "调整参数", color="#ffcc66", hovercolor="#ffbb33")
    buttons['exit'] = Button(ax_button_exit, "退出", color="#cccccc", hovercolor="#aaaaaa")

    # 连接点击事件
    buttons['start'].on_clicked(on_start)
    buttons['pause'].on_clicked(on_pause)
    buttons['save'].on_clicked(on_save)
    buttons['restart'].on_clicked(on_restart)
    buttons['exit'].on_clicked(on_exit)

    print("[DEBUG] 所有按钮已创建并连接事件")

    # 添加键盘事件支持（备用方案）
    def on_key_press(event):
        print(f"[DEBUG] 键盘按键: {event.key}")
        if event.key == ' ':
            # 空格键切换开始/暂停
            if engine.running:
                on_pause(None)
            else:
                on_start(None)
        elif event.key == 's':
            # 's' 键保存图表
            on_save(None)
        elif event.key == 'escape':
            # ESC 键退出
            on_exit(None)
        elif event.key == '1':
            # 数字键1: 开始
            on_start(None)
        elif event.key == '2':
            # 数字键2: 暂停
            on_pause(None)
        elif event.key == '3':
            # 数字键3: 保存
            on_save(None)
        elif event.key == '4':
            # 数字键4: 退出
            on_exit(None)
        elif event.key == '5':
            # 数字键5: 调整参数
            on_restart(None)

    fig.canvas.mpl_connect('key_press_event', on_key_press)
    print("[DEBUG] 键盘事件已连接: 空格键(开始/暂停), s(保存), ESC(退出), 1/2/3/4/5(对应按钮)")

    timer = fig.canvas.new_timer(interval=200)
    timer.add_callback(refresh_frame)
    timer.start()
    print(f"[DEBUG] 定时器已启动，间隔 {200}ms")

    ax_map.set_xlabel("X坐标 (米)", fontsize=9, labelpad=5)
    ax_map.set_ylabel("Y坐标 (米)", fontsize=9, labelpad=5)
    ax_map.grid(True, linestyle="--", alpha=0.3)
    ax_map.set_aspect("equal", adjustable="box")
    ax_map.legend(loc="lower left", fontsize=7, framealpha=0.8, fancybox=True)
    # 调整地图刻度标签
    ax_map.tick_params(axis='both', which='major', labelsize=7)

    print("[DEBUG] 开始显示窗口...")
    print("=" * 60)
    print("使用说明:")
    print("鼠标控制:")
    print("  1. 点击 '开始' 按钮启动仿真")
    print("  2. 点击 '暂停' 按钮停止仿真")
    print("  3. 点击 '保存图表' 保存当前指标图表")
    print("  4. 点击 '调整参数' 调整参数并重新仿真")
    print("  5. 点击 '退出' 关闭窗口")
    print("键盘快捷键:")
    print("  - 空格键: 开始/暂停切换")
    print("  - 's' 键: 保存图表")
    print("  - ESC 键: 退出程序")
    print("  - 数字键1: 开始仿真")
    print("  - 数字键2: 暂停仿真")
    print("  - 数字键3: 保存图表")
    print("  - 数字键4: 退出程序")
    print("  - 数字键5: 调整参数")
    print("=" * 60)
    print("提示: 如果按钮点击无响应，请尝试键盘快捷键")
    print("调试信息将在控制台显示")
    print("调整参数功能: 点击'调整参数'按钮或按'5'键，可在控制台调整参数后重启仿真")

    plt.show()


if __name__ == "__main__":
    main()
