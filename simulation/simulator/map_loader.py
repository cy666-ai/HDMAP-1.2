import os
import math
import osmnx as ox
import networkx as nx
from shapely.geometry import LineString
from config import MAP_PATH, OSM_BBOX, BASE_DIR, MAP_DIR

ox.settings.use_cache = True
ox.settings.log_console = False

# 本地 OSM 文件路径
OSM_FILE_PATH = os.path.join(os.path.dirname(BASE_DIR), 'map.osm')

# 道路过滤条件 (保留主干道和次干道，过滤支路、小巷、人行道)
MAIN_ROADS_FILTER = '["highway"~"motorway|trunk|primary|secondary|tertiary"]'

# 道路地图缓存路径（主干道和次干道）
MAP_PATH_MAIN = os.path.join(MAP_DIR, "njupt_sanpailu_main_roads.graphml")

def _filter_selected_roads(graph):
    """保留主干道和次干道（motorway, trunk, primary, secondary, tertiary），删除其他道路。"""
    import re
    highway_pattern = re.compile(r"motorway|trunk|primary|secondary|tertiary")
    edges_to_remove = []
    for u, v, key, data in graph.edges(keys=True, data=True):
        highway = data.get("highway", "")
        if isinstance(highway, list):
            highway = highway[0] if highway else ""
        if not highway_pattern.search(str(highway)):
            edges_to_remove.append((u, v, key))
    for u, v, key in edges_to_remove:
        graph.remove_edge(u, v, key)
    # 移除孤立节点
    isolated_nodes = [node for node in graph.nodes() if graph.degree(node) == 0]
    graph.remove_nodes_from(isolated_nodes)
    return graph


def load_map():
    """加载南京邮电大学三牌楼校区机动车道路网（主干道和次干道）。依赖本地地图文件，不进行网络下载。"""
    # 优先使用本地 OSM 文件
    if os.path.exists(OSM_FILE_PATH):
        print(f"正在从本地 OSM 文件加载地图: {OSM_FILE_PATH}")
        # 检查文件大小，避免尝试加载空的或无效的 OSM 文件
        file_size = os.path.getsize(OSM_FILE_PATH)
        if file_size < 1024:  # 小于 1KB 的文件可能不包含完整的道路数据
            raise RuntimeError(f"OSM 文件过小 ({file_size} 字节)，可能不包含道路数据。请提供有效的 OSM 文件。")
        try:
            # 尝试使用 custom_filter（osmnx 1.x 风格）
            graph = ox.graph_from_xml(
                OSM_FILE_PATH,
                simplify=True,
                retain_all=True,
                custom_filter=MAIN_ROADS_FILTER,
            )
        except TypeError as e:
            if "custom_filter" in str(e):
                # osmnx 2.x 不支持 custom_filter，先加载全部道路再过滤
                print("检测到 osmnx 2.x，将加载全部道路后过滤主干道...")
                graph = ox.graph_from_xml(
                    OSM_FILE_PATH,
                    simplify=True,
                    retain_all=True,
                )
                graph = _filter_selected_roads(graph)
            else:
                raise
        except Exception as e:
            raise RuntimeError(f"从 OSM 文件加载失败: {e}。请检查文件格式是否正确。") from e

        # 检查是否成功加载了道路数据
        if len(graph.nodes) < 2:
            raise RuntimeError(f"OSM 文件未包含足够的道路数据 (仅 {len(graph.nodes)} 个节点)。请提供有效的 OSM 文件。")
        graph = ox.distance.add_edge_lengths(graph)
        graph = ox.add_edge_speeds(graph)
        # 确保speed_kph不为null或nan，确保length不为0
        for u, v, key, data in graph.edges(keys=True, data=True):
            speed = data.get('speed_kph')
            # 检查speed_kph是否为nan或None
            if speed is None or (isinstance(speed, float) and math.isnan(speed)):
                data['speed_kph'] = 30.0  # 默认速度 30 km/h

            length = data.get('length')
            # 如果length为0，设置为一个小的正数避免除以0
            if length is not None and length == 0:
                data['length'] = 0.1  # 设置为0.1米避免计算错误

        graph = ox.add_edge_travel_times(graph)
        ox.save_graphml(graph, MAP_PATH_MAIN)
        print(f"道路地图（主干道和次干道）已处理并保存到 {MAP_PATH_MAIN}")
        return graph

    # 如果本地 OSM 文件不存在，尝试加载缓存的 GraphML 文件
    if os.path.exists(MAP_PATH_MAIN):
        try:
            graph = ox.load_graphml(MAP_PATH_MAIN)
            # 检查缓存文件是否有效
            if len(graph.nodes) < 2:
                raise RuntimeError(f"缓存的 GraphML 文件无效 (仅 {len(graph.nodes)} 个节点)。请删除缓存文件或提供有效的 OSM 文件。")
            print(f"已从缓存加载道路地图（主干道和次干道）: {MAP_PATH_MAIN}")
            return graph
        except Exception as e:
            raise RuntimeError(f"从缓存文件加载失败: {e}。请检查缓存文件是否损坏。") from e

    # 如果都没有，抛出错误
    raise RuntimeError(
        "未找到本地地图文件。请执行以下操作之一：\n"
        f"1. 在项目根目录放置 map.osm 文件（路径: {OSM_FILE_PATH}）\n"
        f"2. 或者，在 {MAP_PATH_MAIN} 放置已缓存的 GraphML 文件\n"
        "程序已取消网络下载功能，仅支持本地地图文件。"
    )


def extract_edge_geometries(graph):
    """提取路段几何，用于绘图。"""
    edges = []
    for u, v, key, data in graph.edges(keys=True, data=True):
        geometry = data.get("geometry")
        if geometry is None:
            point_u = (graph.nodes[u]["x"], graph.nodes[u]["y"])
            point_v = (graph.nodes[v]["x"], graph.nodes[v]["y"])
            geometry = LineString([point_u, point_v])
        edges.append(geometry)
    return edges
