import math
from shapely.geometry import Point


class RSU:
    """RSU类：部署、覆盖范围、缓存利用率统计。"""

    def __init__(self, rid, x, y, radius, cache_capacity):
        self.rid = rid
        self.x = x
        self.y = y
        self.radius = radius
        self.cache_capacity = cache_capacity
        self.cache_list = []

    def in_range(self, vehicle):
        return self.distance_to((vehicle.x, vehicle.y)) <= self.radius

    def distance_to(self, point):
        """计算RSU与点之间的球面距离（米）

        使用球面距离公式（大圆距离）：
        distance = R * acos(sin(lat1)·sin(lat2) + cos(lat1)·cos(lat2)·cos(lon2 - lon1))

        其中R是地球半径（6371000米）
        """
        # 地球半径（米）
        R = 6371000.0

        # 将经纬度转换为弧度
        lat1 = math.radians(self.y)  # self.y是纬度
        lon1 = math.radians(self.x)  # self.x是经度
        lat2 = math.radians(point[1])  # point[1]是纬度
        lon2 = math.radians(point[0])  # point[0]是经度

        # 计算球面距离
        dlon = lon2 - lon1
        dlat = lat2 - lat1

        # 使用haversine公式，数值稳定性更好
        a = math.sin(dlat/2)**2 + math.cos(lat1) * math.cos(lat2) * math.sin(dlon/2)**2
        c = 2 * math.atan2(math.sqrt(a), math.sqrt(1-a))
        distance = R * c

        return distance

    def cache_utilization(self):
        return min(1.0, len(self.cache_list) / max(1, self.cache_capacity))

    def add_tile(self, tile_id):
        if tile_id not in self.cache_list:
            self.cache_list.append(tile_id)
            if len(self.cache_list) > self.cache_capacity:
                self.cache_list.pop(0)


def deploy_rsus(graph, interval_meters, radius, cache_capacity):
    """沿道路自动部署RSU，优先在十字路口（节点）部署，然后在边上每 interval_meters 间隔部署。"""
    rsus = []
    count = 0
    MAX_RSU = 30

    # 辅助函数：计算两点间的球面距离（米）
    def haversine_distance(lon1, lat1, lon2, lat2):
        R = 6371000.0  # 地球半径（米）
        lat1_rad = math.radians(lat1)
        lon1_rad = math.radians(lon1)
        lat2_rad = math.radians(lat2)
        lon2_rad = math.radians(lon2)
        dlat = lat2_rad - lat1_rad
        dlon = lon2_rad - lon1_rad
        a = math.sin(dlat/2)**2 + math.cos(lat1_rad) * math.cos(lat2_rad) * math.sin(dlon/2)**2
        c = 2 * math.atan2(math.sqrt(a), math.sqrt(1-a))
        return R * c

    # 1. 在节点（十字路口）部署RSU，按节点度（连接道路数）排序，优先部署主要十字路口
    node_candidates = []
    for node_id, data in graph.nodes(data=True):
        x = data.get("x")
        y = data.get("y")
        if x is not None and y is not None:
            degree = graph.degree(node_id)
            node_candidates.append((x, y, node_id, degree))

    # 按度降序排序，度越高表示交叉口越重要
    node_candidates.sort(key=lambda item: item[3], reverse=True)

    # 先部署节点RSU，但最多部署 MAX_RSU/2 个，为边上部署留出空间
    max_node_rsu = max(10, MAX_RSU // 2)  # 至少10个节点，最多一半
    node_positions = []
    for x, y, node_id, degree in node_candidates:
        if count >= max_node_rsu:
            break
        rsu = RSU(
            rid=f"RSU_{count}",
            x=x,
            y=y,
            radius=radius,
            cache_capacity=cache_capacity,
        )
        rsus.append(rsu)
        node_positions.append((x, y, node_id))
        count += 1

    # 2. 在边上按间隔部署RSU，跳过距离节点太近的位置（避免重复）
    # 最小距离阈值（米）：小于此距离则认为太近
    MIN_DISTANCE_FROM_NODE = radius  # 使用半径作为阈值

    # 遍历所有边，按长度排序（从长到短）
    for u, v, data in sorted(graph.edges(data=True), key=lambda e: e[2].get("length", 0), reverse=True):
        geometry = data.get("geometry")
        if geometry is None:
            continue

        # 获取边的长度（米），如果不存在则使用几何长度近似转换
        length_meters = data.get("length")
        if length_meters is None or length_meters <= 0:
            # 粗略近似：1度约111km
            length_meters = geometry.length * 111000

        # 如果边长度小于间隔，则跳过
        if length_meters < interval_meters:
            continue

        # 计算需要部署的点数量（从0.5间隔开始，避免与节点重复）
        num_points = int(length_meters / interval_meters)
        if num_points < 1:
            continue

        # 沿边部署
        for i in range(1, num_points + 1):
            if count >= MAX_RSU:
                return rsus

            position_meters = i * interval_meters - interval_meters / 2  # 偏移半个间隔
            if position_meters >= length_meters:
                break

            # 计算比例位置
            ratio = position_meters / length_meters
            point = geometry.interpolate(ratio, normalized=True)
            point_coords = (point.x, point.y)

            # 检查是否距离任何节点太近
            too_close = False
            for node_x, node_y, _ in node_positions:
                distance = haversine_distance(point_coords[0], point_coords[1], node_x, node_y)
                if distance < MIN_DISTANCE_FROM_NODE:
                    too_close = True
                    break

            if not too_close:
                rsu = RSU(
                    rid=f"RSU_{count}",
                    x=point.x,
                    y=point.y,
                    radius=radius,
                    cache_capacity=cache_capacity,
                )
                rsus.append(rsu)
                count += 1

    # 3. 后处理：去除距离过近的非节点RSU
    MIN_DISTANCE_BETWEEN_RSUS = radius / 2  # 75米，RSU之间最小距离

    # 识别节点RSU（位置与节点位置匹配）
    node_rsu_indices = []
    non_node_rsu_indices = []
    for idx, rsu in enumerate(rsus):
        is_node_rsu = False
        for node_x, node_y, _ in node_positions:
            if abs(rsu.x - node_x) < 1e-9 and abs(rsu.y - node_y) < 1e-9:
                is_node_rsu = True
                break
        if is_node_rsu:
            node_rsu_indices.append(idx)
        else:
            non_node_rsu_indices.append(idx)

    print(f"[RSU部署] 初始: 节点RSU {len(node_rsu_indices)}个, 非节点RSU {len(non_node_rsu_indices)}个")

    # 检查非节点RSU之间的距离，标记过近的需要移除
    to_remove = []
    for i in range(len(non_node_rsu_indices)):
        idx_i = non_node_rsu_indices[i]
        if idx_i in to_remove:
            continue
        rsu_i = rsus[idx_i]
        for j in range(i + 1, len(non_node_rsu_indices)):
            idx_j = non_node_rsu_indices[j]
            if idx_j in to_remove:
                continue
            rsu_j = rsus[idx_j]
            distance = haversine_distance(rsu_i.x, rsu_i.y, rsu_j.x, rsu_j.y)
            if distance < MIN_DISTANCE_BETWEEN_RSUS:
                # 移除后部署的RSU（ID更大的）
                if int(rsu_i.rid.split('_')[1]) < int(rsu_j.rid.split('_')[1]):
                    to_remove.append(idx_j)
                    print(f"[RSU部署] 移除距离过近的RSU: {rsu_j.rid} (距离 {distance:.1f}米 < {MIN_DISTANCE_BETWEEN_RSUS}米)")
                else:
                    to_remove.append(idx_i)
                    print(f"[RSU部署] 移除距离过近的RSU: {rsu_i.rid} (距离 {distance:.1f}米 < {MIN_DISTANCE_BETWEEN_RSUS}米)")
                    break

    # 移除标记的RSU
    if to_remove:
        to_remove.sort(reverse=True)  # 从后往前删除，避免索引变化
        for idx in to_remove:
            removed_rsu = rsus.pop(idx)
        print(f"[RSU部署] 移除了 {len(to_remove)} 个距离过近的非节点RSU")
        # 重新识别节点/非节点RSU（因为索引已变化）
        node_rsu_indices = []
        non_node_rsu_indices = []
        for idx, rsu in enumerate(rsus):
            is_node_rsu = False
            for node_x, node_y, _ in node_positions:
                if abs(rsu.x - node_x) < 1e-9 and abs(rsu.y - node_y) < 1e-9:
                    is_node_rsu = True
                    break
            if is_node_rsu:
                node_rsu_indices.append(idx)
            else:
                non_node_rsu_indices.append(idx)

    print(f"[RSU部署] 最终RSU总数: {len(rsus)} (节点: {len(node_rsu_indices)}个, 非节点: {len(non_node_rsu_indices)}个)")

    return rsus
