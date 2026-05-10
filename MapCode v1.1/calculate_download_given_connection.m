function prob = calculate_download_given_connection(RSU, tile)
    % 在已连接条件下下载特定瓦片的概率
    % 基于瓦片属性、RSU 状态等

    % 基础概率
    base_prob = 0.5;

    % 瓦片流行度影响
    popularity_factor = tile.popularity;

    % 瓦片层级影响（高层级可能更重要）
    layer_factor = 1.0 / tile.layer;

    % 瓦片大小影响（大文件下载概率低）
    size_factor = 1 / sqrt(tile.size);

    % RSU 负载影响
    load_factor = 1 - (RSU.used_capacity / RSU.capacity) * 0.5;

    % 综合概率
    prob = base_prob * popularity_factor * layer_factor * size_factor * load_factor;
end

%% 辅助函数：贝叶斯更新
