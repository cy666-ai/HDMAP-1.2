import os
import random
import copy
import time
import math
import networkx as nx
from .map_loader import load_map, extract_edge_geometries
from .vehicle import Vehicle
from .rsu import RSU, deploy_rsus
from matlab_api import run_algorithm
from metrics import MetricsTracker
from config import (
    NUM_VEHICLES,
    MAX_TIME_STEPS,
    VEHICLE_SPEED_RANGE,
    RSU_INTERVAL_METERS,
    RSU_RADIUS,
    RSU_CACHE_CAPACITY,
    TIME_STEP_SECONDS,
    ALGORITHM_ORDER,
    TURN_LEFT_PROB,
    TURN_STRAIGHT_PROB,
    TURN_RIGHT_PROB,
)


class SimulationEngine:
    """时间片仿真引擎，负责车辆移动、RSU连接和指标统计。"""

    def __init__(self):
        self.graph = load_map()
        self.edge_geometries = extract_edge_geometries(self.graph)
        self.rsus = deploy_rsus(self.graph, RSU_INTERVAL_METERS, RSU_RADIUS, RSU_CACHE_CAPACITY)
        self.rsus_by_algorithm = self._clone_rsu_profiles()
        self.vehicles = self._create_vehicles(NUM_VEHICLES)
        self.step_index = 0
        self.running = False
        self.metrics = MetricsTracker(ALGORITHM_ORDER)
        self.selected_algorithm = ALGORITHM_ORDER[0]
        self.last_connections = []

    def _clone_rsu_profiles(self):
        rsu_profiles = {}
        for alg in ALGORITHM_ORDER:
            rsu_profiles[alg] = [RSU(rsu.rid, rsu.x, rsu.y, rsu.radius, rsu.cache_capacity) for rsu in self.rsus]
        return rsu_profiles

    def _create_vehicles(self, count):
        vehicles = []
        nodes = [nid for nid, data in self.graph.nodes(data=True) if data.get("x") is not None and data.get("y") is not None]
        if len(nodes) < 2:
            raise RuntimeError("地图节点不足，无法生成车辆。")

        created = 0
        for vid in range(count):
            start = random.choice(nodes)
            end = random.choice(nodes)
            while end == start:
                end = random.choice(nodes)
            try:
                path_nodes = nx.shortest_path(self.graph, start, end, weight="length")
            except (nx.NetworkXNoPath, nx.NodeNotFound):
                continue
            path_edges = self._build_path_edges(path_nodes)
            if not path_edges:
                continue
            speed_kmh = random.uniform(*VEHICLE_SPEED_RANGE)
            # 传递路径节点和图引用以支持转向检测
            vehicle = Vehicle(vid, path_edges, path_nodes, self.graph, speed_kmh)
            vehicles.append(vehicle)
            created += 1
            # 调试信息
            total_length_degrees = sum(edge.length for edge in path_edges)
            # 转换为米（近似）
            lat_avg = 32.08
            lat_rad = math.radians(lat_avg)
            meters_per_degree_lat = 111111.0
            meters_per_degree_lon = 111111.0 * math.cos(lat_rad)
            # 简单近似：平均转换因子
            meters_per_degree = (meters_per_degree_lat + meters_per_degree_lon) / 2.0
            total_length_meters = total_length_degrees * meters_per_degree
            print(f"[DEBUG] 车辆 {vid} 创建: 起点 {start} -> 终点 {end}, {len(path_edges)} 条边, 总长 {total_length_degrees:.6f} 度 ({total_length_meters:.1f} 米), 速度 {speed_kmh:.1f} km/h")

        print(f"[DEBUG] 成功创建 {created}/{count} 辆车")
        return vehicles

    def _build_path_edges(self, path_nodes):
        edges = []
        for u, v in zip(path_nodes, path_nodes[1:]):
            edge_data = self.graph.get_edge_data(u, v)
            if not edge_data:
                continue
            edge_props = edge_data[list(edge_data.keys())[0]]
            geometry = edge_props.get("geometry")
            if geometry is None:
                point_u = (self.graph.nodes[u]["x"], self.graph.nodes[u]["y"])
                point_v = (self.graph.nodes[v]["x"], self.graph.nodes[v]["y"])
                from shapely.geometry import LineString
                geometry = LineString([point_u, point_v])
            edges.append(geometry)
        return edges

    def _nearest_rsu(self, vehicle, rsu_list):
        candidate = None
        best_distance = float("inf")
        for rsu in rsu_list:
            distance = rsu.distance_to((vehicle.x, vehicle.y))
            if distance <= rsu.radius and distance < best_distance:
                candidate = rsu
                best_distance = distance
        return candidate

    def step(self):
        """执行一个时间片仿真，更新车辆位置与算法指标。"""
        start_time = time.perf_counter()

        if self.step_index >= MAX_TIME_STEPS:
            print(f"[ENGINE] 已达到最大时间步 {MAX_TIME_STEPS}")
            return False

        self.step_index += 1
        self.last_connections = []

        # 重置所有车辆的请求瓦片状态
        for vehicle in self.vehicles:
            vehicle.is_requesting_tile = False

        print(f"[ENGINE] 执行第 {self.step_index} 步，车辆数: {len(self.vehicles)}")

        for vehicle in self.vehicles:
            if vehicle.is_finished():
                continue
            vehicle.step(TIME_STEP_SECONDS)

        for alg in ALGORITHM_ORDER:
            rsu_list = self.rsus_by_algorithm[alg]
            total_requests = 0
            hit_count = 0
            delay_sum = 0.0
            utility_sum = 0.0
            alg_time_sum = 0.0

            for vehicle in self.vehicles:
                nearest_rsu = self._nearest_rsu(vehicle, rsu_list)
                if nearest_rsu is None:
                    continue
                total_requests += 1
                input_payload = {
                    "rsu_id": nearest_rsu.rid,
                    "tile_id": vehicle.current_tile(),
                    "x": vehicle.x,
                    "y": vehicle.y,
                    "speed": vehicle.speed_kmh,
                    "turn_intent": random.choices(["straight", "left", "right"], weights=[TURN_STRAIGHT_PROB, TURN_LEFT_PROB, TURN_RIGHT_PROB])[0],
                    "cache_cap": nearest_rsu.cache_capacity,
                    "algorithm": alg,
                }
                # 如果这是选定算法，标记车辆正在请求瓦片
                if alg == self.selected_algorithm:
                    vehicle.is_requesting_tile = True
                result = run_algorithm(input_payload)
                hit = bool(result.get("hit", False))
                if hit:
                    nearest_rsu.add_tile(vehicle.current_tile())
                    hit_count += 1
                delay_sum += float(result.get("delay", 0.0))
                utility_sum += float(result.get("utility", 0.0))
                alg_time_sum += float(result.get("alg_time", 0.0))

                if alg == self.selected_algorithm:
                    self.last_connections.append({
                        "vehicle": vehicle,
                        "rsu": nearest_rsu,
                        "hit": hit,
                    })

            avg_delay = delay_sum / total_requests if total_requests else 0.0
            miss_rate = 1.0 - (hit_count / total_requests) if total_requests else 0.0
            avg_utilization = sum(r.cache_utilization() for r in rsu_list) / max(len(rsu_list), 1)
            avg_alg_time = alg_time_sum / max(total_requests, 1)
            hit_rate = hit_count / total_requests if total_requests else 0.0

            self.metrics.record_step(
                alg,
                hit_rate=hit_rate,
                avg_delay=avg_delay,
                total_utility=utility_sum,
                cache_utilization=avg_utilization,
                miss_rate=miss_rate,
                avg_alg_time=avg_alg_time,
            )

        elapsed = time.perf_counter() - start_time
        if elapsed > 0.1:  # 如果超过100ms
            print(f"[PERF] step() 耗时: {elapsed*1000:.1f}ms")
        return True

    def get_state(self):
        return {
            "vehicles": [vehicle.current_position() for vehicle in self.vehicles if vehicle.x is not None],
            "rsus": [(rsu.x, rsu.y, rsu.radius) for rsu in self.rsus],
            "connections": self.last_connections,
            "step": self.step_index,
        }
