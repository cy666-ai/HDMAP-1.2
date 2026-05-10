%% 效用计算与净收益生成函数
% 实现论文第3章效用计算模块

%% 3.4 效用计算与净收益生成
function net_profit = calculate_net_profit(params, download_prob, tiles, t)
    % 计算每个瓦片的净预期收益 W_net
    % W_net = 下载概率 × 瓦片收益 - 缓存成本 - 未命中云端成本

    fprintf('    计算瓦片净预期收益...\n');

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

        % 调试信息（前10个瓦片）
        if i <= 10 && t == 1
            fprintf('      瓦片 %d (L%d): p=%.3f, 收益=%.2f, 缓存成本=%.2f, 云端成本=%.2f, W_net=%.2f\n', ...
                    i, tile.layer, download_prob_tile, expected_reward, ...
                    cache_cost, cloud_cost, w_net);
        end
    end

    % 显示净收益统计
    display_net_profit_stats(net_profit, tiles);

    fprintf('    净收益计算完成\n');
end

%% 辅助函数：显示净收益统计
function display_net_profit_stats(net_profit, tiles)
    % 显示净收益统计信息

    fprintf('\n净预期收益统计：\n');

    % 整体统计
    fprintf('  整体统计：\n');
    fprintf('    最小值：%.4f，最大值：%.4f\n', min(net_profit), max(net_profit));
    fprintf('    平均值：%.4f，中位数：%.4f\n', mean(net_profit), median(net_profit));
    fprintf('    标准差：%.4f\n', std(net_profit));

    % 正收益 vs 负收益统计
    positive_profits = net_profit(net_profit > 0);
    negative_profits = net_profit(net_profit <= 0);

    fprintf('  正收益瓦片：%d/%d (%.1f%%)\n', ...
            length(positive_profits), length(net_profit), ...
            length(positive_profits)/length(net_profit)*100);

    if ~isempty(positive_profits)
        fprintf('    平均正收益：%.4f，最大正收益：%.4f\n', ...
                mean(positive_profits), max(positive_profits));
    end

    if ~isempty(negative_profits)
        fprintf('    平均负收益：%.4f，最小负收益：%.4f\n', ...
                mean(negative_profits), min(negative_profits));
    end

    % 按层级统计
    fprintf('  按层级统计：\n');
    layers = unique([tiles.layer]);
    for layer = layers
        layer_indices = find([tiles.layer] == layer);
        layer_profits = net_profit(layer_indices);

        positive_count = sum(layer_profits > 0);
        total_count = length(layer_profits);

        fprintf('    L%d: 瓦片 %d，正收益 %d (%.1f%%)，平均收益 %.4f\n', ...
                layer, total_count, positive_count, ...
                positive_count/total_count*100, mean(layer_profits));
    end

    % 按收益分箱统计
    fprintf('  按收益范围统计：\n');
    bins = [-inf, -10, -5, -1, 0, 1, 5, 10, inf];
    bin_labels = {'<-10', '-10~-5', '-5~-1', '-1~0', '0~1', '1~5', '5~10', '>10'};

    for b = 1:length(bins)-1
        lower = bins(b);
        upper = bins(b+1);

        if b == 1
            indices = find(net_profit <= upper);
        elseif b == length(bins)-1
            indices = find(net_profit > lower);
        else
            indices = find(net_profit > lower & net_profit <= upper);
        end

        if ~isempty(indices)
            fprintf('    %s: %d 瓦片 (%.1f%%)\n', ...
                    bin_labels{b}, length(indices), ...
                    length(indices)/length(net_profit)*100);
        end
    end
end

%% 辅助函数：计算效用密度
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
function total_utility = calculate_total_utility(cache_set, net_profit)
    % 计算缓存集合的总效用
    % 总效用 = Σ_{i∈缓存集合} W_net(i)

    if isempty(cache_set)
        total_utility = 0;
    else
        total_utility = sum(net_profit(cache_set));
    end
end

%% 辅助函数：验证缓存集合可行性
function is_feasible = validate_cache_set(cache_set, tiles, RSUs, dependency_matrix)
    % 验证缓存集合是否满足约束条件
    % 1. RSU 容量约束
    % 2. 层级依赖约束

    is_feasible = true;

    % 检查 RSU 容量约束
    for r = 1:length(RSUs)
        % 找出该 RSU 缓存的瓦片
        RSU_tiles = cache_set([tiles(cache_set).RSU_id] == r);

        % 计算总大小
        total_size = sum([tiles(RSU_tiles).size]);

        % 检查是否超容量
        if total_size > RSUs(r).capacity
            fprintf('      RSU %d 容量超限：%d > %d\n', r, total_size, RSUs(r).capacity);
            is_feasible = false;
        end
    end

    % 检查层级依赖约束
    for i = 1:length(cache_set)
        tile_id = cache_set(i);
        tile = tiles(tile_id);

        % 获取该瓦片的所有依赖
        dependencies = find(dependency_matrix(tile_id, :));

        % 检查每个依赖是否都在缓存集合中
        for dep_id = dependencies
            if ~ismember(dep_id, cache_set)
                fprintf('      依赖违规：瓦片 %d (L%d) 依赖瓦片 %d (L%d) 未缓存\n', ...
                        tile_id, tile.layer, dep_id, tiles(dep_id).layer);
                is_feasible = false;
            end
        end
    end

    if is_feasible
        fprintf('      缓存集合验证通过\n');
    else
        fprintf('      缓存集合验证失败\n');
    end
end

%% 辅助函数：计算缓存命中率
function hit_rate = calculate_hit_rate(requests, cache_set, tiles)
    % 计算给定请求序列和缓存集合的命中率

    if isempty(requests)
        hit_rate = 0;
        return;
    end

    hit_count = 0;
    total_requests = length(requests);

    for i = 1:total_requests
        if ismember(requests(i), cache_set)
            hit_count = hit_count + 1;
        end
    end

    hit_rate = hit_count / total_requests;
end

%% 辅助函数：计算平均传输延迟
function avg_delay = calculate_average_delay(requests, cache_set, tiles, params)
    % 计算平均传输延迟
    % 命中：本地延迟（低）
    % 未命中：云端延迟（高）

    if isempty(requests)
        avg_delay = 0;
        return;
    end

    total_delay = 0;
    total_requests = length(requests);

    for i = 1:total_requests
        if ismember(requests(i), cache_set)
            % 命中：本地延迟（与瓦片大小成正比）
            tile_size = tiles(requests(i)).size;
            delay = tile_size * 0.1; % 简化模型
        else
            % 未命中：云端延迟（更高）
            tile_size = tiles(requests(i)).size;
            delay = tile_size * 1.0; % 云端延迟更高
        end

        total_delay = total_delay + delay;
    end

    avg_delay = total_delay / total_requests;
end

%% 辅助函数：计算带宽利用率
function bandwidth_utilization = calculate_bandwidth_utilization(requests, cache_set, tiles, params)
    % 计算带宽利用率
    % 基于实际传输数据量和带宽容量

    if isempty(requests)
        bandwidth_utilization = 0;
        return;
    end

    total_data = 0;
    total_requests = length(requests);

    for i = 1:total_requests
        tile_size = tiles(requests(i)).size;

        if ~ismember(requests(i), cache_set)
            % 未命中：需要从云端下载，占用带宽
            total_data = total_data + tile_size;
        end
        % 命中：本地传输，不占用骨干网带宽（简化）
    end

    % 带宽利用率 = 总数据量 / (带宽 × 时间)
    % 简化：假设每个请求在一个时间单位内
    bandwidth_utilization = total_data / (params.bandwidth * total_requests);
end

%% 辅助函数：生成权值数组（正收益/负成本）
function weights = generate_weight_array(net_profit)
    % 生成权值数组，用于 MWC 算法
    % 正收益：权值为正，表示选择该瓦片的收益
    % 负成本：权值为负，表示不选择该瓦片的成本

    num_tiles = length(net_profit);
    weights = zeros(1, num_tiles);

    for i = 1:num_tiles
        if net_profit(i) > 0
            % 正收益：选择该瓦片获得收益
            weights(i) = net_profit(i);
        else
            % 负成本：不选择该瓦片节省成本（负收益）
            weights(i) = net_profit(i); % 负值
        end
    end
end