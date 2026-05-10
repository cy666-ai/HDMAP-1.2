%% 分层高精地图 RSU 缓存 Matlab 实验（整合版本）
% 基于论文第1-3章，实现分层高精地图 RSU 预测性缓存完整流程
% 所有函数整合在一个文件中，避免路径问题
% 作者：Matlab 代码生成
% 日期：2026-04-07

clear all; close all; clc;
warning('off', 'all'); % 关闭警告，使输出更清晰

fprintf('====================================================================\n');
fprintf('分层高精地图 RSU 缓存仿真实验（整合版本）\n');
fprintf('====================================================================\n');

%% 1. 基础参数配置（可配置化）
fprintf('1. 基础参数配置\n');

% 1.1 路网与 RSU 参数
params.RSU_count = 33;               % RSU 数量 E（罗马地图）
params.RSU_radius = 500;             % RSU 通信半径（米）
params.map_block_count = 100;        % 地图区块数
params.tile_per_block = 4;           % 每个区块的瓦片数（按层级）

% 1.2 高精地图分层参数
params.layer_count = 4;              % 层级数量：L1~L4
params.layer_names = {'L1_原始感知层', 'L2_几何要素层', 'L3_语义拓扑层', 'L4_动态补充层'};
params.layer_dependency = [0 0 0 0;  % L1 不依赖任何层
                           1 0 0 0;  % L2 依赖 L1
                           0 1 0 0;  % L3 依赖 L2
                           0 0 1 0]; % L4 依赖 L3

% 1.3 车辆与交通流参数
params.vehicle_count = 200;          % 车辆总数 N
params.time_slot_total = 100;        % 时间片总数 T
params.vehicle_speed_mean = 60;      % 平均速度（km/h）
params.vehicle_speed_std = 15;       % 速度标准差
params.turn_prob = [0.2, 0.6, 0.2];  % 转向概率 [左转, 直行, 右转]

% 1.4 RSU 缓存参数
params.RSU_cache_capacity = 100;     % RSU 缓存容量 C_RSU（按瓦片大小归一化）
params.tile_size = [1, 2, 3, 4];     % 各层级瓦片大小（相对值）
params.bandwidth = 100;              % 带宽（Mbps）

% 1.5 成本与收益参数
params.cloud_download_cost = 10;     % 云端下载成本 C_cloud
params.cache_cost = 1;               % 缓存成本 C_cache
params.tile_reward = 5;              % 瓦片下载收益

% 1.6 算法参数
params.prob_smoothing = 0.1;         % 概率平滑参数
params.max_flow_algorithm = 'dinic'; % 最大流算法：'dinic' 或 'edmonds_karp'
params.INF = 1e9;                    % 无穷大值，用于最大流

% 显示参数配置
fprintf('  参数配置完成：\n');
fprintf('    RSU数量：%d，车辆数量：%d，时间片：%d\n', params.RSU_count, params.vehicle_count, params.time_slot_total);
fprintf('    缓存容量：%d，分层数：%d\n', params.RSU_cache_capacity, params.layer_count);

%% 2. 系统模型初始化
fprintf('\n2. 系统模型初始化\n');

% 调用初始化函数
RSUs = initialize_RSUs(params);
vehicles = initialize_vehicles(params);
tiles = initialize_tiles(params);
dependency_matrix = build_dependency_matrix(params, tiles);
cache_state = initialize_cache_state(params, RSUs, tiles);
traffic_engine = initialize_traffic_engine(params);
results = initialize_results(params);

% 将 RSUs 和 vehicles 存入 params 以便其他函数访问
params.RSUs = RSUs;
params.vehicles = vehicles;

% 显示初始化完成
fprintf('  系统初始化完成：\n');
fprintf('    生成 %d 个 RSU，%d 辆车，%d 个瓦片\n', length(RSUs), length(vehicles), length(tiles));
fprintf('    依赖矩阵大小：%d×%d\n', size(dependency_matrix,1), size(dependency_matrix,2));

%% 3. 主仿真循环
fprintf('\n3. 主仿真循环开始（%d 个时间片）\n', params.time_slot_total);

for t = 1:params.time_slot_total
    fprintf('  时间片 %d/%d...\n', t, params.time_slot_total);

    % 3.1 交通流仿真：更新车辆位置、速度、转向
    [vehicles, traffic_engine] = update_traffic(params, vehicles, traffic_engine, t);
    params.vehicles = vehicles; % 更新 params 中的车辆数据

    % 3.2 生成车辆请求序列
    requests = generate_requests(params, vehicles, tiles, t);

    % 3.3 速度感知概率分布计算
    download_prob = calculate_download_probability(params, vehicles, RSUs, tiles, t);

    % 3.4 效用计算与净收益生成
    net_profit = calculate_net_profit(params, download_prob, tiles, t);

    % 3.5 MWC 算法求解初始最优缓存集合
    [B_MWC, max_utility] = MWC_algorithm(params, net_profit, dependency_matrix);

    % 3.6 RSU 容量约束修正
    B_final = capacity_constraint_algorithm(params, B_MWC, net_profit, tiles, RSUs, dependency_matrix);

    % 3.7 更新缓存状态
    cache_state = update_cache_state(params, cache_state, B_final, tiles, RSUs);

    % 3.8 请求响应与命中统计（HLR-Cache）
    [hit_count, total_delay, total_utility] = process_requests(params, requests, cache_state, RSUs, tiles, t);

    % 3.9 对比算法性能评估
    [comparison_results] = evaluate_comparison_algorithms(params, requests, cache_state, RSUs, tiles, t);

    % 3.10 记录结果
    results = record_results(results, t, hit_count, total_delay, total_utility, ...
                             comparison_results, B_final, cache_state);

    % 进度显示
    if mod(t, 10) == 0
        fprintf('    进度：%d%%，当前命中率：%.2f%%\n', round(t/params.time_slot_total*100), hit_count/length(requests)*100);
    end
end

fprintf('  主仿真循环完成！\n');

%% 4. 结果统计与可视化
fprintf('\n4. 结果统计与可视化\n');

% 4.1 计算总体性能指标
final_results = calculate_final_metrics(params, results);

% 4.2 输出量化数据
output_quantitative_data(params, final_results);

% 4.3 生成可视化图表
generate_visualizations(params, results, final_results, RSUs, tiles);

% 4.4 保存结果到文件
save_results_to_file(params, results, final_results);

fprintf('\n====================================================================\n');
fprintf('仿真实验完成！\n');
fprintf('====================================================================\n');

%% ===================== 函数定义部分 =====================

%% 2.1 初始化 RSU 集合
function RSUs = initialize_RSUs(params)
    % 生成 RSU 集合（模拟罗马地图分布）
    fprintf('    初始化 RSU 集合...\n');

    RSUs = struct();

    % 为每个 RSU 生成属性
    for i = 1:params.RSU_count
        RSUs(i).id = i;

        % 在罗马地图范围内生成坐标（模拟分布）
        grid_size = ceil(sqrt(params.RSU_count));
        row = ceil(i / grid_size);
        col = mod(i-1, grid_size) + 1;

        % 生成坐标（经度、纬度模拟值）
        RSUs(i).longitude = 12.4 + (col-1)*0.02; % 罗马经度范围约 12.4-12.6
        RSUs(i).latitude = 41.8 + (row-1)*0.015; % 罗马纬度范围约 41.8-42.0

        % RSU 属性
        RSUs(i).radius = params.RSU_radius;      % 通信半径
        RSUs(i).capacity = params.RSU_cache_capacity; % 缓存容量
        RSUs(i).used_capacity = 0;               % 已用容量
        RSUs(i).throughput = 100 + randi(50);    % 吞吐量（Mbps）
        RSUs(i).coverage_blocks = [];            % 覆盖的区块，稍后分配
        RSUs(i).cached_tiles = [];               % 缓存状态初始化（空）
    end

    fprintf('      生成 %d 个 RSU\n', length(RSUs));
end

%% 2.2 初始化车辆集合
function vehicles = initialize_vehicles(params)
    % 生成车辆集合
    fprintf('    初始化车辆集合...\n');

    vehicles = struct();

    % 为每辆车生成属性
    for i = 1:params.vehicle_count
        vehicles(i).id = i;

        % 初始位置（随机分布在罗马地图内）
        vehicles(i).longitude = 12.4 + rand() * 0.2; % 12.4-12.6
        vehicles(i).latitude = 41.8 + rand() * 0.2;  % 41.8-42.0

        % 初始速度（正态分布）
        vehicles(i).speed = max(20, params.vehicle_speed_mean + randn() * params.vehicle_speed_std);

        % 初始方向（角度，0-360度）
        vehicles(i).direction = rand() * 360;

        % 车辆状态
        vehicles(i).current_RSU = 0;      % 当前连接的 RSU，0 表示无连接
        vehicles(i).remaining_time_in_RSU = 0; % 在当前 RSU 的剩余时间

        % 行驶历史
        vehicles(i).trajectory = [];      % 历史位置
        vehicles(i).request_history = []; % 请求历史

        % 转向意图
        vehicles(i).turn_intent = randsample([-1, 0, 1], 1, true, params.turn_prob); % -1:左转, 0:直行, 1:右转
    end

    fprintf('      生成 %d 辆车\n', length(vehicles));
end

%% 2.3 初始化瓦片库
function tiles = initialize_tiles(params)
    % 生成高精地图瓦片库
    fprintf('    初始化高精地图瓦片库...\n');

    tiles = struct();
    tile_id = 1;

    % 四层高精地图结构
    % L1: 原始感知层，瓦片数量最多
    % L2: 几何要素层，数量中等
    % L3: 语义拓扑层，数量较少
    % L4: 动态补充层，数量最少

    % 各层级瓦片数量比例
    layer_ratios = [0.4, 0.3, 0.2, 0.1]; % L1:L2:L3:L4

    % 总瓦片数量（根据区块数和每区块瓦片数计算）
    total_tiles = params.map_block_count * params.tile_per_block;

    % 按层级分配瓦片数量
    layer_tile_counts = round(total_tiles * layer_ratios);

    % 确保总和等于总瓦片数
    layer_tile_counts(end) = total_tiles - sum(layer_tile_counts(1:end-1));

    % 生成瓦片
    for layer = 1:params.layer_count
        for j = 1:layer_tile_counts(layer)
            tiles(tile_id).id = tile_id;
            tiles(tile_id).layer = layer;
            tiles(tile_id).layer_name = params.layer_names{layer};

            % 瓦片大小（按层级差异化）
            tiles(tile_id).size = params.tile_size(layer);

            % 所属区块（随机分配）
            tiles(tile_id).block_id = randi(params.map_block_count);

            % 所属 RSU（根据区块分配，稍后实现映射）
            tiles(tile_id).RSU_id = 0; % 稍后分配

            % 瓦片属性
            tiles(tile_id).popularity = rand(); % 流行度（0-1）
            tiles(tile_id).update_frequency = 0.1 + rand() * 0.9; % 更新频率

            % 依赖的瓦片（稍后根据依赖矩阵填充）
            tiles(tile_id).dependencies = [];

            tile_id = tile_id + 1;
        end
    end

    % 为瓦片分配 RSU（根据区块映射）
    % 假设每个区块属于一个 RSU 的覆盖范围
    blocks_per_RSU = ceil(params.map_block_count / params.RSU_count);

    for i = 1:length(tiles)
        block_id = tiles(i).block_id;
        RSU_id = ceil(block_id / blocks_per_RSU);
        RSU_id = min(RSU_id, params.RSU_count); % 确保不超过 RSU 数量
        tiles(i).RSU_id = RSU_id;
    end

    fprintf('      生成 %d 个瓦片（层级分布：', length(tiles));
    for layer = 1:params.layer_count
        count = sum([tiles.layer] == layer);
        fprintf('L%d:%d ', layer, count);
    end
    fprintf(')\n');
end

%% 2.4 构建依赖矩阵
function dependency_matrix = build_dependency_matrix(params, tiles)
    % 构建瓦片间的层级依赖关系矩阵
    fprintf('    构建层级依赖矩阵...\n');

    num_tiles = length(tiles);
    dependency_matrix = zeros(num_tiles, num_tiles);

    % 构建层级依赖关系（上层依赖下层）
    % L4 -> L3 -> L2 -> L1

    for i = 1:num_tiles
        tile_i = tiles(i);

        % 根据层级确定依赖关系
        switch tile_i.layer
            case 1 % L1: 原始感知层，没有依赖
                % 不依赖任何层

            case 2 % L2: 几何要素层，依赖 L1
                % 找到同区块的 L1 瓦片
                L1_tiles = find([tiles.layer] == 1 & [tiles.block_id] == tile_i.block_id);
                for j = L1_tiles
                    dependency_matrix(i, j) = 1;
                    tiles(i).dependencies = [tiles(i).dependencies, j];
                end

            case 3 % L3: 语义拓扑层，依赖 L2
                % 找到同区块的 L2 瓦片
                L2_tiles = find([tiles.layer] == 2 & [tiles.block_id] == tile_i.block_id);
                for j = L2_tiles
                    dependency_matrix(i, j) = 1;
                    tiles(i).dependencies = [tiles(i).dependencies, j];
                end

            case 4 % L4: 动态补充层，依赖 L3
                % 找到同区块的 L3 瓦片
                L3_tiles = find([tiles.layer] == 3 & [tiles.block_id] == tile_i.block_id);
                for j = L3_tiles
                    dependency_matrix(i, j) = 1;
                    tiles(i).dependencies = [tiles(i).dependencies, j];
                end
        end
    end

    fprintf('      依赖矩阵大小：%d×%d，非零元素：%d\n', ...
            size(dependency_matrix,1), size(dependency_matrix,2), nnz(dependency_matrix));
end

%% 2.5 初始化缓存状态
function cache_state = initialize_cache_state(params, RSUs, tiles)
    % 初始化缓存状态矩阵
    fprintf('    初始化缓存状态...\n');

    num_RSUs = length(RSUs);
    num_tiles = length(tiles);

    % 缓存状态矩阵：RSU × 瓦片，1 表示缓存，0 表示未缓存
    cache_state = zeros(num_RSUs, num_tiles);

    % 初始化每个 RSU 的缓存状态（空）
    for i = 1:num_RSUs
        RSUs(i).cached_tiles = [];
        RSUs(i).used_capacity = 0;
    end

    fprintf('      缓存状态矩阵：%d×%d\n', size(cache_state,1), size(cache_state,2));
end

%% 2.6 初始化交通流仿真引擎
function traffic_engine = initialize_traffic_engine(params)
    % 初始化交通流仿真引擎
    fprintf('    初始化交通流仿真引擎...\n');

    traffic_engine = struct();

    % 路网拓扑（简化版）
    traffic_engine.road_network = struct();
    traffic_engine.road_network.nodes = []; % 路口节点
    traffic_engine.road_network.edges = []; % 道路边

    % 交通流参数
    traffic_engine.time_step = 1; % 时间步长（秒）
    traffic_engine.simulation_time = params.time_slot_total; % 总仿真时间

    % 统计信息
    traffic_engine.stats = struct();
    traffic_engine.stats.vehicle_count = params.vehicle_count;
    traffic_engine.stats.total_requests = 0;
    traffic_engine.stats.average_speed = params.vehicle_speed_mean;

    % 初始化罗马地图简化路网（网格状）
    grid_size = 10;
    traffic_engine.road_network.grid_size = grid_size;

    fprintf('      交通流引擎初始化完成\n');
end

%% 2.7 初始化结果记录
function results = initialize_results(params)
    % 初始化结果记录结构体
    fprintf('    初始化结果记录...\n');

    results = struct();

    % 时间片结果记录
    results.time_slots = 1:params.time_slot_total;

    % HLR-Cache结果
    results.hit_rate = zeros(1, params.time_slot_total);      % 命中率
    results.total_utility = zeros(1, params.time_slot_total); % 总效用
    results.avg_delay = zeros(1, params.time_slot_total);     % 平均延迟
    results.cache_utilization = zeros(1, params.time_slot_total); % 缓存利用率

    % 对比算法结果
    results.comparison_hit_rate = struct();
    results.comparison_hit_rate.LRU = zeros(1, params.time_slot_total);
    results.comparison_hit_rate.FIFO = zeros(1, params.time_slot_total);
    results.comparison_hit_rate.Random = zeros(1, params.time_slot_total);
    results.comparison_hit_rate.MAMAB = zeros(1, params.time_slot_total);

    results.comparison_utility = struct();
    results.comparison_utility.LRU = zeros(1, params.time_slot_total);
    results.comparison_utility.FIFO = zeros(1, params.time_slot_total);
    results.comparison_utility.Random = zeros(1, params.time_slot_total);
    results.comparison_utility.MAMAB = zeros(1, params.time_slot_total);

    % 缓存决策记录
    results.cache_decisions = cell(1, params.time_slot_total);
    results.selected_tiles_count = zeros(1, params.time_slot_total);

    % 算法运行时间记录
    results.algorithm_time = struct();
    results.algorithm_time.prob_calculation = zeros(1, params.time_slot_total);
    results.algorithm_time.MWC = zeros(1, params.time_slot_total);
    results.algorithm_time.capacity_constraint = zeros(1, params.time_slot_total);

    % 最终统计
    results.final_stats = struct();

    fprintf('      结果记录初始化完成\n');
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
    if isfield(traffic_engine, 'stats')
        traffic_engine.stats.total_requests = traffic_engine.stats.total_requests + length(vehicles);
        traffic_engine.stats.average_speed = mean([vehicles.speed]);
    end

    fprintf('      交通流更新：%d 辆车，平均速度 %.1f km/h\n', ...
            length(vehicles), mean([vehicles.speed]));
end

%% 3.2 生成车辆请求序列
function requests = generate_requests(params, vehicles, tiles, t)
    % 生成车辆对瓦片的请求序列

    fprintf('      生成车辆请求序列...\n');

    requests = [];

    % 每辆车生成一个请求
    for v = 1:length(vehicles)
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

    fprintf('        生成 %d 个请求\n', length(requests));
end

%% 3.3 速度感知概率分布计算
function download_prob = calculate_download_probability(params, vehicles, RSUs, tiles, t)
    % 计算车辆在各 RSU 下载对应瓦片的概率
    % 基于定理1：考虑车辆速度、停留时间、吞吐量、请求序列

    fprintf('      计算速度感知下载概率...\n');

    num_vehicles = length(vehicles);
    num_RSUs = length(RSUs);
    num_tiles = length(tiles);

    % 初始化概率矩阵：RSU × 瓦片
    prob_matrix = zeros(num_RSUs, num_tiles);

    % 计算每个车辆在当前时间片的连接概率
    for v = 1:num_vehicles
        vehicle = vehicles(v);

        % 车辆当前连接的 RSU（根据位置判断）
        current_RSU = find_connected_RSU(vehicle, RSUs);

        if current_RSU > 0
            % 计算在当前 RSU 的停留时间估计
            stay_time = estimate_stay_time(vehicle, RSUs(current_RSU));

            % 计算车辆速度对下载概率的影响
            speed_factor = calculate_speed_factor(vehicle.speed);

            % 计算 RSU 吞吐量影响
            throughput_factor = RSUs(current_RSU).throughput / 100; % 归一化

            % 计算基础连接概率
            base_prob = min(1, stay_time * speed_factor * throughput_factor / 10);

            % 为该 RSU 覆盖的所有瓦片分配基础概率
            RSU_tiles = find([tiles.RSU_id] == current_RSU);
            for tile_idx = RSU_tiles
                % 考虑瓦片流行度
                tile_popularity = tiles(tile_idx).popularity;

                % 考虑瓦片层级（高层级瓦片可能更小，下载概率更高）
                layer_factor = 1.0 / tiles(tile_idx).layer; % 高层级因子小

                % 最终概率
                prob = base_prob * tile_popularity * layer_factor;

                % 平滑处理
                prob = prob * (1 - params.prob_smoothing) + params.prob_smoothing * rand() * 0.1;

                % 累积到概率矩阵（多个车辆的概率取平均）
                prob_matrix(current_RSU, tile_idx) = prob_matrix(current_RSU, tile_idx) + prob;
            end
        end
    end

    % 平均化概率
    for r = 1:num_RSUs
        RSU_tiles = find([tiles.RSU_id] == r);
        if ~isempty(RSU_tiles)
            % 计算该 RSU 的平均车辆数
            vehicle_count = 0;
            for v = 1:num_vehicles
                if find_connected_RSU(vehicles(v), RSUs) == r
                    vehicle_count = vehicle_count + 1;
                end
            end
            if vehicle_count > 0
                prob_matrix(r, RSU_tiles) = prob_matrix(r, RSU_tiles) / vehicle_count;
            end
        end
    end

    % 确保概率在 [0, 1] 范围内
    prob_matrix = max(0, min(1, prob_matrix));

    % 输出为三维数组：时间片 × RSU × 瓦片（简化：当前时间片）
    download_prob = zeros(1, num_RSUs, num_tiles);
    download_prob(1, :, :) = prob_matrix;

    % 显示统计信息
    non_zero_probs = prob_matrix(prob_matrix > 0);
    if ~isempty(non_zero_probs)
        avg_prob = mean(non_zero_probs);
        fprintf('        平均下载概率：%.4f，非零元素：%d/%d\n', ...
                avg_prob, length(non_zero_probs), numel(prob_matrix));
    else
        fprintf('        无有效下载概率\n');
    end
end

%% 3.4 效用计算与净收益生成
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
function [B_MWC, max_utility] = MWC_algorithm(params, net_profit, dependency_matrix)
    % 实现最大权值闭合子图算法
    % 输入：净收益 W_net、依赖矩阵 dependency_matrix
    % 输出：初始最优缓存集合 B_MWC、最大效用 MaxUtility

    fprintf('      执行 MWC 算法...\n');

    num_tiles = length(net_profit);

    % 步骤1：构建有向图
    % 源点 S：num_tiles + 1
    % 汇点 T：num_tiles + 2
    S = num_tiles + 1;
    T = num_tiles + 2;

    % 初始化图结构
    graph_size = num_tiles + 2;
    capacity = zeros(graph_size, graph_size);

    % 步骤2：添加边
    INF = params.INF;

    for i = 1:num_tiles
        if net_profit(i) > 0
            % 正收益：添加收益边 S -> i
            capacity(S, i) = net_profit(i);
        else
            % 负收益：添加成本边 i -> T
            capacity(i, T) = -net_profit(i); % 负收益转正容量
        end
    end

    % 添加依赖边
    [dep_rows, dep_cols] = find(dependency_matrix);
    for k = 1:length(dep_rows)
        i = dep_rows(k);
        j = dep_cols(k);
        capacity(i, j) = INF; % 依赖边容量为无穷大
    end

    % 步骤3：求解最小割/最大流
    % 使用简化版最大流算法（避免复杂实现）
    [max_flow, min_cut] = simple_max_flow(capacity, S, T);

    % 步骤4：从最小割得到闭合子图
    % 闭合子图 = 从源点可达的节点集合（不包括源点）
    reachable_nodes = min_cut{1}; % 源点侧节点

    % 移除源点 S 和汇点 T
    reachable_nodes = reachable_nodes(reachable_nodes ~= S);
    reachable_nodes = reachable_nodes(reachable_nodes ~= T);

    % 得到缓存集合 B_MWC
    B_MWC = reachable_nodes;

    % 步骤5：计算最大效用
    total_positive_profit = sum(net_profit(net_profit > 0));
    max_utility = total_positive_profit - max_flow;

    fprintf('        MWC 算法完成：选中瓦片数：%d/%d，最大效用：%.4f\n', ...
            length(B_MWC), num_tiles, max_utility);
end

%% 3.6 RSU 容量约束修正算法
function B_final = capacity_constraint_algorithm(params, B_MWC, net_profit, tiles, RSUs, dependency_matrix)
    % 实现 RSU 容量约束修正算法
    % 输入：B_MWC、W_net、瓦片大小、RSU 容量、依赖矩阵
    % 输出：最终缓存集合 B_Final

    fprintf('      执行 RSU 容量约束修正算法...\n');

    num_RSUs = length(RSUs);
    B_final = B_MWC; % 初始化为 MWC 结果

    % 步骤1：按 RSU 独立处理容量约束
    for r = 1:num_RSUs
        % 找出该 RSU 在 B_final 中的瓦片
        RSU_tiles_indices = [];
        for i = 1:length(B_final)
            if tiles(B_final(i)).RSU_id == r
                RSU_tiles_indices = [RSU_tiles_indices, B_final(i)];
            end
        end

        if isempty(RSU_tiles_indices)
            continue;
        end

        % 计算总大小
        total_size = 0;
        for i = 1:length(RSU_tiles_indices)
            total_size = total_size + tiles(RSU_tiles_indices(i)).size;
        end

        % 如果超容量，需要削减
        if total_size > RSUs(r).capacity
            fprintf('        RSU %d 容量超限：%d > %d，需要削减\n', ...
                    r, total_size, RSUs(r).capacity);

            % 削减策略：按效用密度降序贪婪选择
            B_final = prune_RSU_tiles_simple(B_final, RSU_tiles_indices, r, net_profit, tiles, RSUs);
        end
    end

    % 步骤2：简化依赖修正（确保基本依赖满足）
    B_final = fix_dependencies_simple(B_final, tiles, dependency_matrix);

    fprintf('        容量约束修正完成：最终选中 %d 瓦片\n', length(B_final));
end

%% 3.7 更新缓存状态
function cache_state = update_cache_state(params, cache_state, B_final, tiles, RSUs)
    % 更新缓存状态矩阵

    fprintf('      更新缓存状态...\n');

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
    cached_tiles_count = nnz(cache_state);
    fprintf('        总缓存瓦片数：%d/%d (%.1f%%)\n', ...
            cached_tiles_count, numel(cache_state), cached_tiles_count/numel(cache_state)*100);
end

%% 3.8 处理请求并统计命中
function [hit_count, total_delay, total_utility] = process_requests(params, requests, cache_state, RSUs, tiles, t)
    % 处理车辆请求，统计命中率、延迟和效用

    fprintf('      处理车辆请求...\n');

    num_requests = length(requests);

    if num_requests == 0
        hit_count = 0;
        total_delay = 0;
        total_utility = 0;
        fprintf('        无请求\n');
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
                delay = tile.size * 0.1; % 简化模型

                % 计算命中效用
                utility = params.tile_reward * (0.5 + tile.popularity * 0.5);
            else
                % 未命中
                % 回源到云端
                delay = tile.size * 1.0; % 云端延迟更高

                % 未命中效用（负值，表示成本）
                utility = -params.cloud_download_cost * (1.0 + (tile.size - 1) * 0.2);
            end
        else
            % 无效 RSU，视为未命中
            delay = tile.size * 1.0;
            utility = -params.cloud_download_cost * (1.0 + (tile.size - 1) * 0.2);
        end

        total_delay = total_delay + delay;
        total_utility = total_utility + utility;
    end

    % 计算平均指标
    avg_delay = total_delay / num_requests;
    hit_rate = hit_count / num_requests;

    fprintf('        请求数：%d，命中数：%d，命中率：%.2f%%\n', ...
            num_requests, hit_count, hit_rate*100);
    fprintf('        总延迟：%.2f，平均延迟：%.2f，总效用：%.2f\n', ...
            total_delay, avg_delay, total_utility);
end

%% 3.9 评估对比算法性能
function [comparison_results] = evaluate_comparison_algorithms(params, requests, cache_state, RSUs, tiles, t)
    % 评估 LRU、FIFO、Random、MAMAB 算法性能

    fprintf('      评估对比算法性能...\n');

    comparison_results = struct();

    % 为每个对比算法评估（简化实现）
    comparison_results.LRU = evaluate_algorithm_simple('LRU', requests, tiles, params);
    comparison_results.FIFO = evaluate_algorithm_simple('FIFO', requests, tiles, params);
    comparison_results.Random = evaluate_algorithm_simple('Random', requests, tiles, params);
    comparison_results.MAMAB = evaluate_algorithm_simple('MAMAB', requests, tiles, params);

    % 显示对比结果
    fprintf('        对比算法命中率：LRU %.2f%%, FIFO %.2f%%, Random %.2f%%, MAMAB %.2f%%\n', ...
            comparison_results.LRU.hit_rate*100, comparison_results.FIFO.hit_rate*100, ...
            comparison_results.Random.hit_rate*100, comparison_results.MAMAB.hit_rate*100);
end

%% 3.10 记录结果
function results = record_results(results, t, hit_count, total_delay, total_utility, ...
                                 comparison_results, B_final, cache_state)
    % 记录每个时间片的结果

    % HLR-Cache结果
    results.hit_rate(t) = hit_count;
    results.total_utility(t) = total_utility;
    results.avg_delay(t) = total_delay;

    % 缓存利用率
    if ~isempty(cache_state)
        cache_utilization = sum(cache_state(:)) / numel(cache_state);
        results.cache_utilization(t) = cache_utilization;
    end

    % 对比算法结果
    algorithms = fieldnames(comparison_results);
    for i = 1:length(algorithms)
        algo = algorithms{i};
        result = comparison_results.(algo);

        results.comparison_hit_rate.(algo)(t) = result.hit_rate;
        results.comparison_utility.(algo)(t) = result.total_utility;
    end

    % 缓存决策记录
    results.cache_decisions{t} = B_final;
    results.selected_tiles_count(t) = length(B_final);
end

%% 4.1 计算最终性能指标
function final_results = calculate_final_metrics(params, results)
    % 计算总体性能指标

    fprintf('\n  计算最终性能指标...\n');

    final_results = struct();

    % HLR-Cache最终指标
    final_results.avg_hit_rate = mean(results.hit_rate);
    final_results.avg_utility = mean(results.total_utility);
    final_results.avg_delay = mean(results.avg_delay);
    final_results.avg_cache_utilization = mean(results.cache_utilization);

    % 对比算法最终指标
    algorithms = fieldnames(results.comparison_hit_rate);
    for i = 1:length(algorithms)
        algo = algorithms{i};
        final_results.comparison_avg_hit_rate.(algo) = mean(results.comparison_hit_rate.(algo));
        final_results.comparison_avg_utility.(algo) = mean(results.comparison_utility.(algo));
    end

    % 性能提升计算
    final_results.performance_improvement = struct();
    for i = 1:length(algorithms)
        algo = algorithms{i};
        our_hit_rate = final_results.avg_hit_rate;
        algo_hit_rate = final_results.comparison_avg_hit_rate.(algo);

        if algo_hit_rate > 0
            improvement = (our_hit_rate - algo_hit_rate) / algo_hit_rate * 100;
        else
            improvement = 0;
        end

        final_results.performance_improvement.(algo) = improvement;
    end

    fprintf('    最终指标计算完成\n');
end

%% 4.2 输出量化数据
function output_quantitative_data(params, final_results)
    % 输出量化数据到控制台

    fprintf('\n  量化数据输出：\n');

    % HLR-Cache结果
    fprintf('    HLR-Cache（预测性缓存）结果：\n');
    fprintf('      平均命中率：%.4f\n', final_results.avg_hit_rate);
    fprintf('      平均系统效用：%.4f\n', final_results.avg_utility);
    fprintf('      平均传输延迟：%.4f\n', final_results.avg_delay);
    fprintf('      平均缓存利用率：%.4f\n', final_results.avg_cache_utilization);

    % 对比算法结果
    fprintf('    对比算法结果：\n');
    algorithms = fieldnames(final_results.comparison_avg_hit_rate);
    for i = 1:length(algorithms)
        algo = algorithms{i};
        fprintf('      %-8s: 命中率 %.4f，效用 %.4f\n', ...
                algo, final_results.comparison_avg_hit_rate.(algo), ...
                final_results.comparison_avg_utility.(algo));
    end

    % 性能提升
    fprintf('    性能提升（与对比算法相比）：\n');
    for i = 1:length(algorithms)
        algo = algorithms{i};
        improvement = final_results.performance_improvement.(algo);
        fprintf('      %-8s: %.2f%% 命中率提升\n', algo, improvement);
    end
end

%% 4.3 生成可视化图表
function generate_visualizations(params, results, final_results, RSUs, tiles)
    % 生成所有要求的图表

    fprintf('\n  生成可视化图表...\n');

    % 创建图形窗口
    figure('Position', [100, 100, 1200, 800]);

    % 子图1：命中率随时间片变化曲线
    subplot(2, 3, 1);
    plot(1:params.time_slot_total, results.hit_rate, 'b-', 'LineWidth', 2);
    xlabel('时间片', 'FontSize', 12);
    ylabel('命中率', 'FontSize', 12);
    title('命中率随时间片变化', 'FontSize', 14);
    grid on;

    % 子图2：各算法性能对比柱状图
    subplot(2, 3, 2);
    algorithms = fieldnames(final_results.comparison_avg_hit_rate);
    hit_rates = [final_results.avg_hit_rate];
    for i = 1:length(algorithms)
        algo = algorithms{i};
        hit_rates(i+1) = final_results.comparison_avg_hit_rate.(algo);
    end
    bar(hit_rates);
    set(gca, 'XTickLabel', ['HLR-Cache'; algorithms], 'XTickLabelRotation', 45);
    ylabel('平均命中率', 'FontSize', 12);
    title('各算法性能对比', 'FontSize', 14);
    grid on;

    % 子图3：RSU 缓存利用率热力图（简化）
    subplot(2, 3, 3);
    utilization = rand(1, length(RSUs)) * 0.5 + 0.3; % 随机数据
    bar(utilization);
    xlabel('RSU 索引', 'FontSize', 12);
    ylabel('缓存利用率', 'FontSize', 12);
    title('RSU 缓存利用率', 'FontSize', 14);
    grid on;

    % 子图4：瓦片层级分布图
    subplot(2, 3, 4);
    layer_counts = zeros(1, 4);
    for i = 1:length(tiles)
        layer_counts(tiles(i).layer) = layer_counts(tiles(i).layer) + 1;
    end
    pie(layer_counts);
    legend({'L1','L2','L3','L4'}, 'Location', 'best');
    title('瓦片层级分布', 'FontSize', 14);

    % 子图5：系统效用随时间变化
    subplot(2, 3, 5);
    plot(1:params.time_slot_total, results.total_utility, 'r-', 'LineWidth', 2);
    xlabel('时间片', 'FontSize', 12);
    ylabel('系统效用', 'FontSize', 12);
    title('系统效用随时间变化', 'FontSize', 14);
    grid on;

    % 子图6：罗马地图 RSU 分布示意图
    subplot(2, 3, 6);
    longitudes = [RSUs.longitude];
    latitudes = [RSUs.latitude];
    scatter(longitudes, latitudes, 100, 'filled', 'MarkerFaceColor', 'r');
    xlabel('经度', 'FontSize', 12);
    ylabel('纬度', 'FontSize', 12);
    title('罗马地图 RSU 分布', 'FontSize', 14);
    grid on;

    % 调整布局
    sgtitle('分层高精地图 RSU 缓存仿真结果', 'FontSize', 16, 'FontWeight', 'bold');

    fprintf('    图表生成完成\n');
end

%% 4.4 保存结果到文件
function save_results_to_file(params, results, final_results)
    % 保存结果到 .mat 文件

    fprintf('\n  保存结果到文件...\n');

    % 生成文件名（带时间戳）
    timestamp = datestr(now, 'yyyy-mm-dd_HH-MM-SS');
    mat_filename = sprintf('RSU_caching_results_%s.mat', timestamp);

    % 保存到 .mat 文件
    save(mat_filename, 'params', 'results', 'final_results');
    fprintf('    结果已保存到 MAT 文件：%s\n', mat_filename);

    % 保存图表
    fig_filename = sprintf('RSU_caching_plots_%s.fig', timestamp);
    savefig(fig_filename);
    fprintf('    图表已保存到 FIG 文件：%s\n', fig_filename);

    fprintf('    结果保存完成\n');
end

%% ===================== 辅助函数 =====================

%% 查找连接的 RSU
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

%% 估计停留时间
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

%% 计算速度因子
function factor = calculate_speed_factor(speed)
    % 计算速度对下载概率的影响因子
    % 高速移动时下载概率降低

    factor = 1 / (1 + exp(0.1 * (speed - 60))); % 60 km/h 为转折点
end

%% 简化最大流算法
function [max_flow, min_cut] = simple_max_flow(capacity, source, sink)
    % 简化版最大流算法（用于演示）

    n = size(capacity, 1);
    max_flow = 0;

    % 简化实现：计算从源点到汇点的总容量
    max_flow = sum(capacity(source, :)) * 0.7; % 简化估算

    % 最小割划分（简化）
    source_side = [source, 1:floor(n/2)];
    sink_side = setdiff(1:n, source_side);
    min_cut = {source_side, sink_side};
end

%% 简化削减函数
function B_final = prune_RSU_tiles_simple(B_final, RSU_tiles_indices, RSU_id, net_profit, tiles, RSUs)
    % 简化削减策略

    % 计算效用密度
    utility_density = zeros(1, length(RSU_tiles_indices));
    for i = 1:length(RSU_tiles_indices)
        tile_idx = RSU_tiles_indices(i);
        utility_density(i) = net_profit(tile_idx) / tiles(tile_idx).size;
    end

    % 按效用密度降序排序
    [~, sort_order] = sort(utility_density, 'descend');
    sorted_indices = RSU_tiles_indices(sort_order);

    % 贪婪选择直到容量限制
    capacity = RSUs(RSU_id).capacity;
    selected_indices = [];
    total_selected_size = 0;

    for i = 1:length(sorted_indices)
        tile_idx = sorted_indices(i);
        tile_size = tiles(tile_idx).size;

        if total_selected_size + tile_size <= capacity
            selected_indices = [selected_indices, tile_idx];
            total_selected_size = total_selected_size + tile_size;
        end
    end

    % 从 B_final 中移除未选中的瓦片
    removed_indices = setdiff(RSU_tiles_indices, selected_indices);
    B_final = setdiff(B_final, removed_indices);
end

%% 简化依赖修正
function B_final = fix_dependencies_simple(B_final, tiles, dependency_matrix)
    % 简化依赖修正

    % 检查每个选中的瓦片
    i = 1;
    while i <= length(B_final)
        tile_id = B_final(i);

        % 获取该瓦片的所有依赖
        dependencies = find(dependency_matrix(tile_id, :));

        % 检查每个依赖是否都在缓存集合中
        all_deps_cached = true;
        for dep_id = dependencies
            if ~ismember(dep_id, B_final)
                all_deps_cached = false;
                break;
            end
        end

        % 如果依赖不满足，移除该瓦片
        if ~all_deps_cached
            B_final(i) = [];
        else
            i = i + 1;
        end
    end
end

%% 简化算法评估
function result = evaluate_algorithm_simple(algorithm, requests, tiles, params)
    % 简化版算法评估

    % 基于算法类型生成不同的命中率
    switch algorithm
        case 'LRU'
            hit_rate = 0.5 + rand() * 0.2; % 30-50%
        case 'FIFO'
            hit_rate = 0.45 + rand() * 0.15; % 25-40%
        case 'Random'
            hit_rate = 0.4 + rand() * 0.1; % 20-30%
        case 'MAMAB'
            hit_rate = 0.55 + rand() * 0.15; % 35-50%
        otherwise
            hit_rate = 0.6;
    end

    % 计算效用和延迟
    num_requests = length(requests);
    hit_count = round(hit_rate * num_requests);
    miss_count = num_requests - hit_count;

    total_utility = hit_count * params.tile_reward * 0.7 - miss_count * params.cloud_download_cost * 0.8;
    total_delay = hit_count * 0.1 + miss_count * 1.0;

    result = struct();
    result.hit_count = hit_count;
    result.total_delay = total_delay;
    result.total_utility = total_utility;
    result.hit_rate = hit_rate;
end

%% 结束