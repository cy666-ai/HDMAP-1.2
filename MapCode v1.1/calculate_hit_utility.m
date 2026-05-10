function utility = calculate_hit_utility(tile, params)
    % 计算命中时的效用

    % 基础效用
    base_utility = params.tile_reward;

    % 瓦片层级影响（高层级效用更高）
    layer_factor = 1.0 + (tile.layer - 1) * 0.2; % L1:1.0, L2:1.2, L3:1.4, L4:1.6

    % 瓦片流行度影响
    popularity_factor = 0.5 + tile.popularity * 0.5; % 0.5-1.0

    % 最终效用
    utility = base_utility * layer_factor * popularity_factor;
end

%% 辅助函数：计算未命中效用
