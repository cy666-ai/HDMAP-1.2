%% 缓存调度与请求响应函数
% 实现缓存调度、请求响应和命中统计

%% 3.8 处理请求并统计命中
function [hit_count, total_delay, total_utility] = process_requests(params, requests, cache_state, RSUs, tiles, t)
    % 处理车辆请求，统计命中率、延迟和效用

    fprintf('    处理车辆请求...\n');

    num_requests = length(requests);

    if num_requests == 0
        hit_count = 0;
        total_delay = 0;
        total_utility = 0;
        fprintf('      无请求\n');
        return;
    end

    % 初始化统计
    hit_count = 0;
    total_delay = 0;
    total_utility = 0;

    % 处理每个请求
    for i = 1:num_requests
        tile_id = requests(i);

        if tile_id < 1 || tile_id > length(tiles)
            continue; % 无效瓦片 ID
        end

        tile = tiles(tile_id);
        RSU_id = tile.RSU_id;

        % 检查是否命中
        if RSU_id > 0 && RSU_id <= size(cache_state, 1)
            if cache_state(RSU_id, tile_id) == 1
                % 命中
                hit_count = hit_count + 1;

                % 计算命中延迟（本地传输）
                delay = calculate_hit_delay(tile, RSUs(RSU_id), params);

                % 计算命中效用
                utility = calculate_hit_utility(tile, params);
            else
                % 未命中
                % 回源到云端
                delay = calculate_miss_delay(tile, params);

                % 未命中效用（负值，表示成本）
                utility = calculate_miss_utility(tile, params);
            end
        else
            % 无效 RSU，视为未命中
            delay = calculate_miss_delay(tile, params);
            utility = calculate_miss_utility(tile, params);
        end

        total_delay = total_delay + delay;
        total_utility = total_utility + utility;
    end

    % 计算平均指标
    avg_delay = total_delay / num_requests;
    hit_rate = hit_count / num_requests;

    fprintf('      请求数：%d，命中数：%d，命中率：%.2f%%\n', ...
            num_requests, hit_count, hit_rate*100);
    fprintf('      总延迟：%.2f，平均延迟：%.2f，总效用：%.2f\n', ...
            total_delay, avg_delay, total_utility);
end

%% 3.7 更新缓存状态
function cache_state = update_cache_state(params, cache_state, B_final, tiles, RSUs)
    % 更新缓存状态矩阵

    fprintf('    更新缓存状态...\n');

    % 重置缓存状态
    cache_state(:) = 0;

    % 更新每个 RSU 的缓存状态
    for i = 1:length(RSUs)
        RSUs(i).cached_tiles = [];
        RSUs(i).used_capacity = 0;
    end

    % 设置新的缓存状态
    for i = 1:length(B_final)
        tile_id = B_final(i);
        tile = tiles(tile_id);
        RSU_id = tile.RSU_id;

        if RSU_id > 0 && RSU_id <= size(cache_state, 1)
            cache_state(RSU_id, tile_id) = 1;

            % 更新 RSU 缓存信息
            RSUs(RSU_id).cached_tiles = [RSUs(RSU_id).cached_tiles, tile_id];
            RSUs(RSU_id).used_capacity = RSUs(RSU_id).used_capacity + tile.size;
        end
    end

    % 显示缓存状态统计
    display_cache_stats(cache_state, RSUs, tiles);

    fprintf('      缓存状态更新完成\n');
end

%% 3.2 生成车辆请求序列
function requests = generate_requests(params, vehicles, tiles, t)
    % 生成车辆对瓦片的请求序列

    fprintf('    生成车辆请求序列...\n');

    num_vehicles = length(vehicles);
    requests = [];

    % 每辆车生成一个请求
    for v = 1:num_vehicles
        vehicle = vehicles(v);

        % 确定车辆当前连接的 RSU
        RSU_id = find_connected_RSU(vehicle, params.RSUs);

        if RSU_id > 0
            % 从该 RSU 覆盖的瓦片中随机选择一个
            RSU_tiles = find([tiles.RSU_id] == RSU_id);

            if ~isempty(RSU_tiles)
                % 基于流行度加权随机选择
                popularities = [tiles(RSU_tiles).popularity];
                probabilities = popularities / sum(popularities);

                % 使用轮盘赌选择
                cum_prob = cumsum(probabilities);
                rand_val = rand();
                selected_idx = find(cum_prob >= rand_val, 1);

                if ~isempty(selected_idx)
                    tile_id = RSU_tiles(selected_idx);
                    requests = [requests, tile_id];

                    % 记录到车辆历史
                    vehicles(v).request_history = [vehicles(v).request_history, tile_id];
                end
            end
        end
    end

    fprintf('      生成 %d 个请求\n', length(requests));

    % 保存更新后的车辆数据
    params.vehicles = vehicles;
end

%% 3.1 更新交通流
function [vehicles, traffic_engine] = update_traffic(params, vehicles, traffic_engine, t)
    % 更新车辆位置、速度、转向

    % 简化：随机更新车辆状态
    for v = 1:length(vehicles)
        % 更新位置（随机移动）
        vehicles(v).longitude = vehicles(v).longitude + (rand() - 0.5) * 0.01;
        vehicles(v).latitude = vehicles(v).latitude + (rand() - 0.5) * 0.01;

        % 边界检查（罗马地图范围）
        vehicles(v).longitude = max(12.4, min(12.6, vehicles(v).longitude));
        vehicles(v).latitude = max(41.8, min(42.0, vehicles(v).latitude));

        % 更新速度（带随机波动）
        speed_change = randn() * 5; % 5 km/h 标准差
        vehicles(v).speed = max(20, min(120, vehicles(v).speed + speed_change));

        % 更新方向（随机变化）
        vehicles(v).direction = mod(vehicles(v).direction + (rand() - 0.5) * 30, 360);

        % 随机更新转向意图（每10个时间片更新一次）
        if mod(t, 10) == 0
            vehicles(v).turn_intent = randsample([-1, 0, 1], 1, true, params.turn_prob);
        end

        % 更新当前连接的 RSU
        vehicles(v).current_RSU = find_connected_RSU(vehicles(v), params.RSUs);

        % 更新在 RSU 的剩余时间
        if vehicles(v).current_RSU > 0
            vehicles(v).remaining_time_in_RSU = estimate_stay_time(vehicles(v), params.RSUs(vehicles(v).current_RSU));
        else
            vehicles(v).remaining_time_in_RSU = 0;
        end
    end

    % 更新交通流统计
    traffic_engine.stats.total_requests = traffic_engine.stats.total_requests + length(vehicles);
    traffic_engine.stats.average_speed = mean([vehicles.speed]);

    fprintf('      交通流更新：%d 辆车，平均速度 %.1f km/h\n', ...
            length(vehicles), traffic_engine.stats.average_speed);
end

%% 辅助函数：计算命中延迟
function delay = calculate_hit_delay(tile, RSU, params)
    % 计算命中时的传输延迟

    % 延迟与瓦片大小成正比，与 RSU 吞吐量成反比
    base_delay = tile.size * 0.1; % 基础延迟系数

    % RSU 负载影响
    load_factor = 1 + (RSU.used_capacity / RSU.capacity) * 0.5;

    % 最终延迟
    delay = base_delay * load_factor;

    % 添加随机抖动
    delay = delay * (0.9 + 0.2 * rand());
end

%% 辅助函数：计算未命中延迟
function delay = calculate_miss_delay(tile, params)
    % 计算未命中时的传输延迟（回源到云端）

    % 云端延迟更高
    base_delay = tile.size * 1.0; % 云端基础延迟系数

    % 网络延迟波动
    network_factor = 1 + rand() * 0.5; % 0-50% 波动

    % 最终延迟
    delay = base_delay * network_factor;
end

%% 辅助函数：计算命中效用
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
function display_cache_stats(cache_state, RSUs, tiles)
    % 显示缓存状态统计信息

    num_RSUs = size(cache_state, 1);
    num_tiles = size(cache_state, 2);

    fprintf('\n缓存状态统计：\n');

    % 整体统计
    cached_tiles_count = nnz(cache_state);
    fprintf('  总缓存瓦片数：%d/%d (%.1f%%)\n', ...
            cached_tiles_count, num_tiles, cached_tiles_count/num_tiles*100);

    % 按 RSU 统计
    fprintf('  按 RSU 统计：\n');
    for r = 1:min(5, num_RSUs) % 显示前5个 RSU
        cached_count = nnz(cache_state(r, :));
        if cached_count > 0
            total_size = RSUs(r).used_capacity;
            capacity = RSUs(r).capacity;
            utilization = total_size / capacity * 100;

            fprintf('    RSU %d: %d 瓦片，大小 %d/%d (%.1f%%)\n', ...
                    r, cached_count, total_size, capacity, utilization);
        end
    end

    % 按层级统计
    fprintf('  按层级统计：\n');
    for layer = 1:4
        layer_tiles = find([tiles.layer] == layer);
        cached_layer_tiles = sum(cache_state(:, layer_tiles), 'all');

        if ~isempty(layer_tiles)
            cache_rate = cached_layer_tiles / length(layer_tiles) * 100;
            fprintf('    L%d: %d/%d (%.1f%%)\n', ...
                    layer, cached_layer_tiles, length(layer_tiles), cache_rate);
        end
    end

    % 缓存命中率估计（基于流行度）
    if cached_tiles_count > 0
        cached_tile_ids = find(any(cache_state, 1));
        avg_popularity = mean([tiles(cached_tile_ids).popularity]);
        fprintf('  缓存瓦片平均流行度：%.4f\n', avg_popularity);
    end
end

%% 辅助函数：查找连接的 RSU（复用概率计算模块中的函数）
function RSU_id = find_connected_RSU(vehicle, RSUs)
    % 根据车辆位置查找连接的 RSU

    min_distance = inf;
    RSU_id = 0;

    for i = 1:length(RSUs)
        distance = sqrt((vehicle.longitude - RSUs(i).longitude)^2 + ...
                        (vehicle.latitude - RSUs(i).latitude)^2) * 111000;

        if distance < RSUs(i).radius && distance < min_distance
            min_distance = distance;
            RSU_id = i;
        end
    end
end

%% 辅助函数：估计停留时间（复用概率计算模块中的函数）
function stay_time = estimate_stay_time(vehicle, RSU)
    % 估计车辆在 RSU 覆盖范围内的停留时间

    speed_mps = vehicle.speed * 1000 / 3600;

    if speed_mps > 0
        stay_time = (2 * RSU.radius) / speed_mps;
    else
        stay_time = 30;
    end

    stay_time = stay_time * (0.8 + 0.4 * rand());
end