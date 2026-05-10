%% 对比算法实现
% 实现 LRU、FIFO、Random、MAMAB 四种基准算法

%% 3.9 评估对比算法性能
function [comparison_results] = evaluate_comparison_algorithms(params, requests, cache_state, RSUs, tiles, t)
    % 评估 LRU、FIFO、Random、MAMAB 算法性能

    fprintf('    评估对比算法性能...\n');

    comparison_results = struct();

    % 为每个对比算法评估
    comparison_results.LRU = evaluate_LRU(params, requests, RSUs, tiles, t);
    comparison_results.FIFO = evaluate_FIFO(params, requests, RSUs, tiles, t);
    comparison_results.Random = evaluate_Random(params, requests, RSUs, tiles, t);
    comparison_results.MAMAB = evaluate_MAMAB(params, requests, RSUs, tiles, t);

    % 显示对比结果
    display_comparison_results(comparison_results, t);
end

%% LRU 算法评估
function result = evaluate_LRU(params, requests, RSUs, tiles, t)
    % LRU（最近最少使用）算法

    persistent lru_cache;
    persistent lru_timestamps;
    persistent lru_initialized;

    % 初始化 LRU 缓存
    if isempty(lru_initialized) || t == 1
        lru_cache = cell(1, length(RSUs));
        lru_timestamps = cell(1, length(RSUs));

        for r = 1:length(RSUs)
            lru_cache{r} = [];
            lru_timestamps{r} = [];
        end

        lru_initialized = true;
    end

    % 处理请求并统计命中
    hit_count = 0;
    total_delay = 0;
    total_utility = 0;

    for i = 1:length(requests)
        tile_id = requests(i);
        tile = tiles(tile_id);
        RSU_id = tile.RSU_id;

        if RSU_id > 0 && RSU_id <= length(RSUs)
            % 检查是否在 LRU 缓存中
            cache_idx = find(lru_cache{RSU_id} == tile_id, 1);

            if ~isempty(cache_idx)
                % 命中
                hit_count = hit_count + 1;

                % 更新时间戳（最近使用）
                lru_timestamps{RSU_id}(cache_idx) = t;

                % 计算延迟和效用
                delay = calculate_hit_delay(tile, RSUs(RSU_id), params);
                utility = calculate_hit_utility(tile, params);
            else
                % 未命中
                % 检查是否需要缓存新瓦片
                if should_cache_LRU(tile, RSU_id, RSUs, lru_cache, lru_timestamps, params)
                    % 添加新瓦片到缓存
                    lru_cache{RSU_id} = [lru_cache{RSU_id}, tile_id];
                    lru_timestamps{RSU_id} = [lru_timestamps{RSU_id}, t];

                    % 检查容量约束
                    lru_cache{RSU_id} = enforce_cache_capacity_LRU(RSU_id, lru_cache, lru_timestamps, tiles, RSUs);
                end

                % 计算延迟和效用
                delay = calculate_miss_delay(tile, params);
                utility = calculate_miss_utility(tile, params);
            end
        else
            % 无效 RSU
            delay = calculate_miss_delay(tile, params);
            utility = calculate_miss_utility(tile, params);
        end

        total_delay = total_delay + delay;
        total_utility = total_utility + utility;
    end

    % 返回结果
    result = struct();
    result.hit_count = hit_count;
    result.total_delay = total_delay;
    result.total_utility = total_utility;
    result.hit_rate = hit_count / max(1, length(requests));
end

%% FIFO 算法评估
function result = evaluate_FIFO(params, requests, RSUs, tiles, t)
    % FIFO（先进先出）算法

    persistent fifo_cache;
    persistent fifo_timestamps;
    persistent fifo_initialized;

    % 初始化 FIFO 缓存
    if isempty(fifo_initialized) || t == 1
        fifo_cache = cell(1, length(RSUs));
        fifo_timestamps = cell(1, length(RSUs));

        for r = 1:length(RSUs)
            fifo_cache{r} = [];
            fifo_timestamps{r} = [];
        end

        fifo_initialized = true;
    end

    % 处理请求并统计命中
    hit_count = 0;
    total_delay = 0;
    total_utility = 0;

    for i = 1:length(requests)
        tile_id = requests(i);
        tile = tiles(tile_id);
        RSU_id = tile.RSU_id;

        if RSU_id > 0 && RSU_id <= length(RSUs)
            % 检查是否在 FIFO 缓存中
            if ismember(tile_id, fifo_cache{RSU_id})
                % 命中
                hit_count = hit_count + 1;

                % FIFO 不更新时间戳
                delay = calculate_hit_delay(tile, RSUs(RSU_id), params);
                utility = calculate_hit_utility(tile, params);
            else
                % 未命中
                % 检查是否需要缓存新瓦片
                if should_cache_FIFO(tile, RSU_id, RSUs, fifo_cache, params)
                    % 添加新瓦片到缓存（队尾）
                    fifo_cache{RSU_id} = [fifo_cache{RSU_id}, tile_id];
                    fifo_timestamps{RSU_id} = [fifo_timestamps{RSU_id}, t];

                    % 检查容量约束
                    fifo_cache{RSU_id} = enforce_cache_capacity_FIFO(RSU_id, fifo_cache, fifo_timestamps, tiles, RSUs);
                end

                delay = calculate_miss_delay(tile, params);
                utility = calculate_miss_utility(tile, params);
            end
        else
            delay = calculate_miss_delay(tile, params);
            utility = calculate_miss_utility(tile, params);
        end

        total_delay = total_delay + delay;
        total_utility = total_utility + utility;
    end

    % 返回结果
    result = struct();
    result.hit_count = hit_count;
    result.total_delay = total_delay;
    result.total_utility = total_utility;
    result.hit_rate = hit_count / max(1, length(requests));
end

%% Random 算法评估
function result = evaluate_Random(params, requests, RSUs, tiles, t)
    % Random（随机缓存）算法

    persistent random_cache;
    persistent random_initialized;

    % 初始化 Random 缓存
    if isempty(random_initialized) || t == 1
        random_cache = cell(1, length(RSUs));

        for r = 1:length(RSUs)
            random_cache{r} = [];
        end

        random_initialized = true;
    end

    % 处理请求并统计命中
    hit_count = 0;
    total_delay = 0;
    total_utility = 0;

    for i = 1:length(requests)
        tile_id = requests(i);
        tile = tiles(tile_id);
        RSU_id = tile.RSU_id;

        if RSU_id > 0 && RSU_id <= length(RSUs)
            % 检查是否在 Random 缓存中
            if ismember(tile_id, random_cache{RSU_id})
                % 命中
                hit_count = hit_count + 1;
                delay = calculate_hit_delay(tile, RSUs(RSU_id), params);
                utility = calculate_hit_utility(tile, params);
            else
                % 未命中
                % 随机决定是否缓存
                if rand() < 0.5 % 50% 概率缓存
                    random_cache{RSU_id} = [random_cache{RSU_id}, tile_id];

                    % 检查容量约束
                    random_cache{RSU_id} = enforce_cache_capacity_Random(RSU_id, random_cache, tiles, RSUs);
                end

                delay = calculate_miss_delay(tile, params);
                utility = calculate_miss_utility(tile, params);
            end
        else
            delay = calculate_miss_delay(tile, params);
            utility = calculate_miss_utility(tile, params);
        end

        total_delay = total_delay + delay;
        total_utility = total_utility + utility;
    end

    % 返回结果
    result = struct();
    result.hit_count = hit_count;
    result.total_delay = total_delay;
    result.total_utility = total_utility;
    result.hit_rate = hit_count / max(1, length(requests));
end

%% MAMAB 算法评估
function result = evaluate_MAMAB(params, requests, RSUs, tiles, t)
    % MAMAB（多臂赌博机）算法

    persistent mamab_cache;
    persistent mamab_rewards;
    persistent mamab_counts;
    persistent mamab_initialized;

    % 初始化 MAMAB 缓存
    if isempty(mamab_initialized) || t == 1
        mamab_cache = cell(1, length(RSUs));
        mamab_rewards = cell(1, length(RSUs));
        mamab_counts = cell(1, length(RSUs));

        for r = 1:length(RSUs)
            mamab_cache{r} = [];
            mamab_rewards{r} = [];
            mamab_counts{r} = [];
        end

        mamab_initialized = true;
    end

    % 处理请求并统计命中
    hit_count = 0;
    total_delay = 0;
    total_utility = 0;

    for i = 1:length(requests)
        tile_id = requests(i);
        tile = tiles(tile_id);
        RSU_id = tile.RSU_id;

        if RSU_id > 0 && RSU_id <= length(RSUs)
            % 检查是否在 MAMAB 缓存中
            cache_idx = find(mamab_cache{RSU_id} == tile_id, 1);

            if ~isempty(cache_idx)
                % 命中
                hit_count = hit_count + 1;

                % 更新奖励统计
                reward = calculate_hit_utility(tile, params);
                mamab_rewards{RSU_id}(cache_idx) = mamab_rewards{RSU_id}(cache_idx) + reward;
                mamab_counts{RSU_id}(cache_idx) = mamab_counts{RSU_id}(cache_idx) + 1;

                delay = calculate_hit_delay(tile, RSUs(RSU_id), params);
                utility = reward;
            else
                % 未命中
                % MAMAB 决策：探索 vs 利用
                if should_cache_MAMAB(tile, RSU_id, mamab_cache, mamab_rewards, mamab_counts, params, t)
                    % 添加新瓦片到缓存
                    mamab_cache{RSU_id} = [mamab_cache{RSU_id}, tile_id];
                    mamab_rewards{RSU_id} = [mamab_rewards{RSU_id}, 0];
                    mamab_counts{RSU_id} = [mamab_counts{RSU_id}, 0];

                    % 检查容量约束
                    [mamab_cache{RSU_id}, mamab_rewards{RSU_id}, mamab_counts{RSU_id}] = ...
                        enforce_cache_capacity_MAMAB(RSU_id, mamab_cache, mamab_rewards, mamab_counts, tiles, RSUs);
                end

                delay = calculate_miss_delay(tile, params);
                utility = calculate_miss_utility(tile, params);
            end
        else
            delay = calculate_miss_delay(tile, params);
            utility = calculate_miss_utility(tile, params);
        end

        total_delay = total_delay + delay;
        total_utility = total_utility + utility;
    end

    % 返回结果
    result = struct();
    result.hit_count = hit_count;
    result.total_delay = total_delay;
    result.total_utility = total_utility;
    result.hit_rate = hit_count / max(1, length(requests));
end

%% LRU 辅助函数
function should_cache = should_cache_LRU(tile, RSU_id, RSUs, lru_cache, lru_timestamps, params)
    % LRU：总是尝试缓存未命中的瓦片

    should_cache = true;
end

function cache = enforce_cache_capacity_LRU(RSU_id, lru_cache, lru_timestamps, tiles, RSUs)
    % 强制 LRU 缓存容量约束

    cache = lru_cache{RSU_id};
    timestamps = lru_timestamps{RSU_id};

    % 计算当前缓存总大小
    total_size = sum([tiles(cache).size]);
    capacity = RSUs(RSU_id).capacity;

    % 如果超容量，移除最近最少使用的瓦片
    while total_size > capacity && ~isempty(cache)
        % 找到最旧的时间戳
        [~, oldest_idx] = min(timestamps);

        % 移除该瓦片
        removed_size = tiles(cache(oldest_idx)).size;
        cache(oldest_idx) = [];
        timestamps(oldest_idx) = [];
        total_size = total_size - removed_size;
    end

    lru_cache{RSU_id} = cache;
    lru_timestamps{RSU_id} = timestamps;
end

%% FIFO 辅助函数
function should_cache = should_cache_FIFO(tile, RSU_id, RSUs, fifo_cache, params)
    % FIFO：总是尝试缓存未命中的瓦片

    should_cache = true;
end

function cache = enforce_cache_capacity_FIFO(RSU_id, fifo_cache, fifo_timestamps, tiles, RSUs)
    % 强制 FIFO 缓存容量约束

    cache = fifo_cache{RSU_id};
    timestamps = fifo_timestamps{RSU_id};

    total_size = sum([tiles(cache).size]);
    capacity = RSUs(RSU_id).capacity;

    % 如果超容量，移除最早进入的瓦片（队头）
    while total_size > capacity && ~isempty(cache)
        % 找到最早的时间戳
        [~, oldest_idx] = min(timestamps);

        removed_size = tiles(cache(oldest_idx)).size;
        cache(oldest_idx) = [];
        timestamps(oldest_idx) = [];
        total_size = total_size - removed_size;
    end

    fifo_cache{RSU_id} = cache;
    fifo_timestamps{RSU_id} = timestamps;
end

%% Random 辅助函数
function cache = enforce_cache_capacity_Random(RSU_id, random_cache, tiles, RSUs)
    % 强制 Random 缓存容量约束

    cache = random_cache{RSU_id};

    total_size = sum([tiles(cache).size]);
    capacity = RSUs(RSU_id).capacity;

    % 如果超容量，随机移除瓦片
    while total_size > capacity && ~isempty(cache)
        % 随机选择一个瓦片移除
        random_idx = randi(length(cache));
        removed_size = tiles(cache(random_idx)).size;
        cache(random_idx) = [];
        total_size = total_size - removed_size;
    end

    random_cache{RSU_id} = cache;
end

%% MAMAB 辅助函数
function should_cache = should_cache_MAMAB(tile, RSU_id, mamab_cache, mamab_rewards, mamab_counts, params, t)
    % MAMAB：基于置信上界（UCB）决策

    % 探索 vs 利用权衡
    exploration_factor = sqrt(2 * log(t + 1));

    % 如果缓存为空，总是缓存
    if isempty(mamab_cache{RSU_id})
        should_cache = true;
        return;
    end

    % 计算当前缓存瓦片的 UCB 值
    ucb_values = zeros(1, length(mamab_cache{RSU_id}));
    for i = 1:length(mamab_cache{RSU_id})
        if mamab_counts{RSU_id}(i) > 0
            avg_reward = mamab_rewards{RSU_id}(i) / mamab_counts{RSU_id}(i);
            ucb = avg_reward + exploration_factor / sqrt(mamab_counts{RSU_id}(i));
        else
            ucb = inf; % 未探索的臂
        end
        ucb_values(i) = ucb;
    end

    % 新瓦片的估计 UCB（基于流行度）
    new_tile_ucb = tile.popularity * 10 + exploration_factor;

    % 如果新瓦片 UCB 高于最差缓存瓦片，则替换
    if new_tile_ucb > min(ucb_values)
        should_cache = true;
    else
        should_cache = false;
    end
end

function [cache, rewards, counts] = enforce_cache_capacity_MAMAB(RSU_id, mamab_cache, mamab_rewards, mamab_counts, tiles, RSUs)
    % 强制 MAMAB 缓存容量约束

    cache = mamab_cache{RSU_id};
    rewards = mamab_rewards{RSU_id};
    counts = mamab_counts{RSU_id};

    total_size = sum([tiles(cache).size]);
    capacity = RSUs(RSU_id).capacity;

    % 如果超容量，移除 UCB 值最低的瓦片
    while total_size > capacity && ~isempty(cache)
        % 计算每个瓦片的平均奖励
        avg_rewards = zeros(1, length(cache));
        for i = 1:length(cache)
            if counts(i) > 0
                avg_rewards(i) = rewards(i) / counts(i);
            else
                avg_rewards(i) = -inf; % 未探索的臂
            end
        end

        % 找到平均奖励最低的瓦片
        [~, worst_idx] = min(avg_rewards);

        % 移除该瓦片
        removed_size = tiles(cache(worst_idx)).size;
        cache(worst_idx) = [];
        rewards(worst_idx) = [];
        counts(worst_idx) = [];
        total_size = total_size - removed_size;
    end

    mamab_cache{RSU_id} = cache;
    mamab_rewards{RSU_id} = rewards;
    mamab_counts{RSU_id} = counts;
end

%% 显示对比结果
function display_comparison_results(comparison_results, t)
    % 显示对比算法的性能结果

    fprintf('\n对比算法性能（时间片 %d）：\n', t);

    algorithms = fieldnames(comparison_results);
    for i = 1:length(algorithms)
        algo = algorithms{i};
        result = comparison_results.(algo);

        fprintf('  %-8s: 命中率 %.2f%%，效用 %.2f，延迟 %.2f\n', ...
                algo, result.hit_rate*100, result.total_utility, result.total_delay);
    end

    % 找出最佳算法
    hit_rates = zeros(1, length(algorithms));
    utilities = zeros(1, length(algorithms));

    for i = 1:length(algorithms)
        algo = algorithms{i};
        result = comparison_results.(algo);
        hit_rates(i) = result.hit_rate;
        utilities(i) = result.total_utility;
    end

    [best_hit_rate, best_hit_idx] = max(hit_rates);
    [best_utility, best_util_idx] = max(utilities);

    fprintf('  最佳命中率：%s (%.2f%%)\n', algorithms{best_hit_idx}, best_hit_rate*100);
    fprintf('  最佳效用：%s (%.2f)\n', algorithms{best_util_idx}, best_utility);
end

%% 辅助函数：计算命中延迟（复用缓存调度模块中的函数）
function delay = calculate_hit_delay(tile, RSU, params)
    base_delay = tile.size * 0.1;
    load_factor = 1 + (RSU.used_capacity / RSU.capacity) * 0.5;
    delay = base_delay * load_factor * (0.9 + 0.2 * rand());
end

%% 辅助函数：计算未命中延迟（复用缓存调度模块中的函数）
function delay = calculate_miss_delay(tile, params)
    base_delay = tile.size * 1.0;
    network_factor = 1 + rand() * 0.5;
    delay = base_delay * network_factor;
end

%% 辅助函数：计算命中效用（复用缓存调度模块中的函数）
function utility = calculate_hit_utility(tile, params)
    base_utility = params.tile_reward;
    layer_factor = 1.0 + (tile.layer - 1) * 0.2;
    popularity_factor = 0.5 + tile.popularity * 0.5;
    utility = base_utility * layer_factor * popularity_factor;
end

%% 辅助函数：计算未命中效用（复用缓存调度模块中的函数）
function utility = calculate_miss_utility(tile, params)
    base_cost = -params.cloud_download_cost;
    size_factor = 1.0 + (tile.size - 1) * 0.2;
    utility = base_cost * size_factor;
end