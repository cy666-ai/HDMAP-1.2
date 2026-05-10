"""
经纬度到米坐标转换模块
将WGS84经纬度转换为以地图中心为原点的本地坐标系（米）
"""

import math

class MetersCoordinateTransformer:
    """将经纬度转换为以地图中心为原点的本地坐标系（米）"""

    def __init__(self, center_lon, center_lat):
        """
        初始化坐标转换器

        Args:
            center_lon: 中心点经度（原点）
            center_lat: 中心点纬度（原点）
        """
        self.center_lon = center_lon
        self.center_lat = center_lat

        # 将中心点纬度转换为弧度
        center_lat_rad = math.radians(center_lat)

        # 计算每度纬度和经度对应的米数
        # 地球半径：6371000米
        self.R = 6371000.0  # 地球半径（米）

        # 1度纬度 ≈ 111,111米
        self.meters_per_degree_lat = 111111.0

        # 1度经度 ≈ 111,111 × cos(纬度)米
        self.meters_per_degree_lon = 111111.0 * math.cos(center_lat_rad)

    def lonlat_to_meters(self, lon, lat):
        """
        将经纬度转换为本地坐标系（米）

        Args:
            lon: 经度
            lat: 纬度

        Returns:
            (x, y) 米坐标，x向东为正，y向北为正
        """
        # 计算与中心点的经度差和纬度差（度）
        delta_lon = lon - self.center_lon  # 经度差
        delta_lat = lat - self.center_lat  # 纬度差

        # 转换为米
        x = delta_lon * self.meters_per_degree_lon  # 东方向
        y = delta_lat * self.meters_per_degree_lat  # 北方向

        return (x, y)

    def meters_to_lonlat(self, x, y):
        """
        将本地坐标系（米）转换为经纬度

        Args:
            x: 东方向坐标（米）
            y: 北方向坐标（米）

        Returns:
            (lon, lat) 经纬度
        """
        # 将米转换为度
        delta_lon = x / self.meters_per_degree_lon
        delta_lat = y / self.meters_per_degree_lat

        # 计算经纬度
        lon = self.center_lon + delta_lon
        lat = self.center_lat + delta_lat

        return (lon, lat)

    @classmethod
    def from_graph(cls, graph):
        """
        从networkx图创建坐标转换器，使用地图中心点作为原点

        Args:
            graph: networkx图，节点包含x,y坐标（经纬度）

        Returns:
            MetersCoordinateTransformer实例
        """
        lons = []
        lats = []

        for node_id, data in graph.nodes(data=True):
            if 'x' in data and 'y' in data:
                lons.append(data['x'])
                lats.append(data['y'])

        if not lons or not lats:
            # 默认中心点（南京邮电大学三牌楼校区中心）
            center_lon, center_lat = 118.7637, 32.0847
        else:
            center_lon = (min(lons) + max(lons)) / 2.0
            center_lat = (min(lats) + max(lats)) / 2.0

        return cls(center_lon, center_lat)

    @classmethod
    def from_bounds(cls, lon_min, lon_max, lat_min, lat_max):
        """
        从经纬度边界创建坐标转换器

        Args:
            lon_min: 最小经度
            lon_max: 最大经度
            lat_min: 最小纬度
            lat_max: 最大纬度

        Returns:
            MetersCoordinateTransformer实例
        """
        center_lon = (lon_min + lon_max) / 2.0
        center_lat = (lat_min + lat_max) / 2.0

        return cls(center_lon, center_lat)