function net_profit = calculate_net_profit(params, download_prob, tiles, t)
    % 计算每个瓦片的净预期收益 W_net
    % W_net = 下载概率 × 瓦片收益 - 缓存成本 - 未命中云端成本

    fprintf('      计算瓦片净预期收益...\n');

    num_tiles = length(tiles);

    % 初始化净收益数组
    net_profit = zeros(1, num_tiles);

    % 提取当前时间片的概率矩阵（简化：使用第一个时间片）
    if ndims(download_prob) == 3
        prob_matrix = squeeze(download_prob(1, :, :)); % RSU × 瓦片
    else
        prob_matrix = download_prob; % 假设已经是二维矩阵
    end

    % 计算每个瓦片的净收益
    for i = 1:num_tiles
        tile = tiles(i);

        % 获取该瓦片在所属 RSU 的下载概率
        RSU_id = tile.RSU_id;
        if RSU_id > 0 && RSU_id <= size(prob_matrix, 1)
            download_prob_tile = prob_matrix(RSU_id, i);
        else
            download_prob_tile = 0.1; % 默认概率
        end

        % 1. 预期收益部分：下载概率 × 瓦片收益
        expected_reward = download_prob_tile * params.tile_reward;

        % 2. 缓存成本部分
        % 缓存成本与瓦片大小成正比
        cache_cost = params.cache_cost * tile.size;

        % 3. 未命中云端成本部分
        % 如果未缓存，需要从云端下载的成本
        cloud_cost = (1 - download_prob_tile) * params.cloud_download_cost;

        % 4. 净预期收益：收益 - 成本
        % 论文公式：W_net = p * R - C_cache - (1-p) * C_cloud
        w_net = expected_reward - cache_cost - cloud_cost;

        % 存储净收益
        net_profit(i) = w_net;
    end

    % 显示净收益统计
    positive_profits = net_profit(net_profit > 0);
    if ~isempty(positive_profits)
        fprintf('        净收益计算完成，正收益瓦片：%d/%d (%.1f%%)\n', ...
                length(positive_profits), length(net_profit), ...
                length(positive_profits)/length(net_profit)*100);
    else
        fprintf('        净收益计算完成，无正收益瓦片\n');
    end
end

%% 3.5 MWC 算法求解初始最优缓存集合
