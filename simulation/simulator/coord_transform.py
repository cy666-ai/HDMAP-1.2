"""
坐标转换子模块：经纬度 ↔ 画布像素坐标互转
根据需求文档实现：将WGS84经纬度映射到画布像素坐标
"""

class CoordinateTransformer:
    """坐标转换器，将经纬度映射到画布像素坐标"""

    def __init__(self, lon_min, lon_max, lat_min, lat_max, canvas_width, canvas_height):
        """
        初始化坐标转换器

        Args:
            lon_min: 最小经度
            lon_max: 最大经度
            lat_min: 最小纬度
            lat_max: 最大纬度
            canvas_width: 画布宽度（像素）
            canvas_height: 画布高度（像素）
        """
        self.lon_min = lon_min
        self.lon_max = lon_max
        self.lat_min = lat_min
        self.lat_max = lat_max
        self.canvas_width = canvas_width
        self.canvas_height = canvas_height

        self.lon_range = lon_max - lon_min
        self.lat_range = lat_max - lat_min

    def lonlat_to_pixel(self, lon, lat):
        """
        将经纬度转换为画布像素坐标

        公式:
        x = (lon - lon_min) / (lon_max - lon_min) * W
        y = (lat_max - lat) / (lat_max - lat_min) * H

        Args:
            lon: 经度
            lat: 纬度

        Returns:
            (x, y) 像素坐标
        """
        if self.lon_range == 0 or self.lat_range == 0:
            return (0, 0)

        x = (lon - self.lon_min) / self.lon_range * self.canvas_width
        y = (self.lat_max - lat) / self.lat_range * self.canvas_height

        return (x, y)

    def pixel_to_lonlat(self, x, y):
        """
        将画布像素坐标转换为经纬度

        Args:
            x: 像素x坐标
            y: 像素y坐标

        Returns:
            (lon, lat) 经纬度
        """
        if self.canvas_width == 0 or self.canvas_height == 0:
            return (self.lon_min, self.lat_min)

        lon = self.lon_min + (x / self.canvas_width) * self.lon_range
        lat = self.lat_max - (y / self.canvas_height) * self.lat_range

        return (lon, lat)

    @classmethod
    def from_graph(cls, graph, canvas_width, canvas_height):
        """
        从networkx图创建坐标转换器

        Args:
            graph: networkx图，节点包含x,y坐标（经纬度）
            canvas_width: 画布宽度
            canvas_height: 画布高度

        Returns:
            CoordinateTransformer实例
        """
        lons = []
        lats = []

        for node_id, data in graph.nodes(data=True):
            if 'x' in data and 'y' in data:
                lons.append(data['x'])
                lats.append(data['y'])

        if not lons or not lats:
            # 默认范围（南京邮电大学三牌楼校区附近）
            lon_min, lon_max = 118.7477, 118.7797
            lat_min, lat_max = 32.0728, 32.0966
        else:
            lon_min, lon_max = min(lons), max(lons)
            lat_min, lat_max = min(lats), max(lats)

        return cls(lon_min, lon_max, lat_min, lat_max, canvas_width, canvas_height)