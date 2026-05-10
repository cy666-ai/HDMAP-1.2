function utility = calculate_miss_utility(tile, params)
    % 计算未命中时的效用（负值，表示成本）

    % 未命中成本
    base_cost = -params.cloud_download_cost;

    % 瓦片大小影响（大文件成本更高）
    size_factor = 1.0 + (tile.size - 1) * 0.2;

    % 最终效用（负值）
    utility = base_cost * size_factor;
end

%% 辅助函数：显示缓存统计
