import random
import math
from shapely.geometry import LineString, Point


class Vehicle:
    """车辆类：在路网中沿路径行驶并发起瓦片请求。
    按照需求文档添加转向模拟和RSU状态跟踪。
    """

    def __init__(self, vid, path_edges, path_nodes=None, graph=None, speed_kmh=30.0):
        """
        初始化车辆

        Args:
            vid: 车辆编号
            path_edges: 路径边缘列表（LineString几何）
            path_nodes: 路径节点ID列表（可选，用于转向检测）
            graph: networkx图（可选，用于路口检测）
            speed_kmh: 速度 km/h
        """
        self.vid = vid
        self.path_edges = path_edges
        self.path_nodes = path_nodes
        self.graph = graph
        self.speed_kmh = speed_kmh
        self.speed_mps = speed_kmh * 1000.0 / 3600.0
        self.current_edge_index = 0
        self.distance_on_edge = 0.0
        self.x = None
        self.y = None
        self.connected_rsu = None
        self.tile_id = None

        # 按照需求文档添加的字段
        self.angle = 0.0  # 行驶角度（弧度）
        self.next_turn = 0  # 下一转向 0-直行 1-左转 2-右转
        self.in_rsu_id = -1  # 当前所在RSU编号，-1表示不在任何RSU中
        self.current_node_index = 0  # 当前路径节点索引
        self.is_requesting_tile = False  # 是否正在请求地图瓦片

        # 计算米到度的转换因子（近似）
        # 使用南京平均纬度 32.08度
        self.lat_avg = 32.08
        lat_rad = math.radians(self.lat_avg)
        self.meters_per_degree_lat = 111111.0  # 1度纬度≈111,111米
        self.meters_per_degree_lon = 111111.0 * math.cos(lat_rad)  # 1度经度≈111,111*cos(lat)米
        # 平均转换因子（近似）
        self.meters_per_degree = (self.meters_per_degree_lat + self.meters_per_degree_lon) / 2.0

        self._initialize_position()

    def _initialize_position(self):
        if not self.path_edges:
            return
        self.distance_on_edge = 0.0
        self.current_edge_index = 0
        self.current_node_index = 0
        self._update_point_on_edge()

    def _update_angle(self):
        """计算车辆当前行驶角度（弧度）"""
        if self.current_edge_index >= len(self.path_edges):
            self.angle = 0.0
            return

        edge = self.path_edges[self.current_edge_index]
        # 获取边缘上的两个点来计算方向
        if edge.length == 0:
            self.angle = 0.0
            return

        # 在当前位置附近取两个点计算方向向量
        offset = min(0.1, edge.length / 2)  # 小偏移量
        d1 = max(0, self.distance_on_edge - offset)
        d2 = min(edge.length, self.distance_on_edge + offset)

        if d1 == d2:
            # 如果偏移量无效，使用起点和终点
            if edge.coords:
                start = edge.coords[0]
                end = edge.coords[-1]
                dx = end[0] - start[0]
                dy = end[1] - start[1]
            else:
                dx, dy = 0, 0
        else:
            p1 = edge.interpolate(d1)
            p2 = edge.interpolate(d2)
            dx = p2.x - p1.x
            dy = p2.y - p1.y

        if dx == 0 and dy == 0:
            self.angle = 0.0
        else:
            self.angle = math.atan2(dy, dx)  # 弧度

    def _check_intersection(self):
        """检查是否到达路口，并更新下一转向"""
        if self.path_nodes is None or self.graph is None:
            # 如果没有节点信息，随机设置转向
            if random.random() < 0.1:  # 10%的概率改变转向
                self.next_turn = random.randint(0, 2)
            return

        # 检查是否到达路径节点（边缘切换时）
        if self.distance_on_edge == 0 and self.current_edge_index > 0:
            # 刚刚切换到新边缘，检查前一个节点是否是路口
            node_idx = self.current_edge_index  # 当前边缘的起点节点索引
            if node_idx < len(self.path_nodes):
                node_id = self.path_nodes[node_idx]
                # 获取节点度数（连接的道路数）
                degree = self.graph.degree(node_id) if node_id in self.graph else 0
                if degree > 2:  # 路口（连接3条或以上道路）
                    # 随机选择下一转向
                    self.next_turn = random.randint(0, 2)  # 0-直行 1-左转 2-右转
                else:
                    self.next_turn = 0  # 直行

    def _update_point_on_edge(self):
        if self.current_edge_index >= len(self.path_edges):
            return
        edge = self.path_edges[self.current_edge_index]
        point = edge.interpolate(min(self.distance_on_edge, edge.length))
        self.x, self.y = point.x, point.y
        self.tile_id = f"tile_{self.current_edge_index}_{int(self.x*1000)}_{int(self.y*1000)}"

        # 计算行驶角度（边缘在当前位置的切线方向）
        self._update_angle()

        # 检查是否到达路口（路径节点）
        self._check_intersection()

    def step(self, dt_seconds=1.0):
        """按时间片移动车辆，保持在道路上。"""
        if self.current_edge_index >= len(self.path_edges):
            return
        # 调试：记录移动前的位置
        old_x, old_y = self.x, self.y
        # 将米转换为度
        remaining_meters = self.speed_mps * dt_seconds
        remaining = remaining_meters / self.meters_per_degree  # 转换为度
        while remaining > 0 and self.current_edge_index < len(self.path_edges):
            edge = self.path_edges[self.current_edge_index]
            rest = edge.length - self.distance_on_edge
            if remaining < rest:
                self.distance_on_edge += remaining
                remaining = 0
            else:
                remaining -= rest
                self.current_edge_index += 1
                self.distance_on_edge = 0.0
            self._update_point_on_edge()
        # 调试：打印位置变化
        if old_x is not None and old_y is not None:
            dist_degrees = math.hypot(self.x - old_x, self.y - old_y) if self.x is not None and self.y is not None else 0
            if dist_degrees > 0:
                # 将度距离转换为米（近似）
                # 使用当前位置的纬度进行更准确转换
                lat_rad = math.radians((old_y + self.y) / 2.0 if self.y is not None else old_y)
                meters_per_degree_lat = 111111.0
                meters_per_degree_lon = 111111.0 * math.cos(lat_rad)
                dx = abs(self.x - old_x) if self.x is not None else 0
                dy = abs(self.y - old_y) if self.y is not None else 0
                # 近似米距离
                dist_meters = math.sqrt((dx * meters_per_degree_lon)**2 + (dy * meters_per_degree_lat)**2)
                print(f"[VEHICLE] 车辆 {self.vid} 从 ({old_x:.6f}, {old_y:.6f}) 移动到 ({self.x:.6f}, {self.y:.6f}) 距离 {dist_degrees:.6f} 度 ({dist_meters:.1f} 米), 速度 {self.speed_kmh:.1f} km/h")

    def current_position(self):
        return (self.x, self.y)

    def current_tile(self):
        return self.tile_id

    def is_finished(self):
        return self.current_edge_index >= len(self.path_edges)

    def distance_to(self, point):
        return math.hypot(self.x - point[0], self.y - point[1])
