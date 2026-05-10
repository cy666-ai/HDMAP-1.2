function utility_density = calculate_utility_density(net_profit, tile_sizes)
    % 计算效用密度（权值/容量）
    % 用于容量约束修正算法

    num_tiles = length(net_profit);
    utility_density = zeros(1, num_tiles);

    for i = 1:num_tiles
        if tile_sizes(i) > 0
            utility_density(i) = net_profit(i) / tile_sizes(i);
        else
            utility_density(i) = net_profit(i); % 零大小特殊情况
        end
    end
end

%% 辅助函数：计算系统总效用
