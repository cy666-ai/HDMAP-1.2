%% 快速性能测试
clear all; close all; clc;
warning('off', 'all');

fprintf('快速测试调整后的算法性能...\n');

% 使用与main_RSU_caching相同的参数，但减少规模
params.RSU_count = 33;
params.RSU_radius = 500;
params.map_block_count = 50;        % 减少区块数
params.tile_per_block = 4;

params.layer_count = 4;
params.layer_names = {'L1_原始感知层', 'L2_几何要素层', 'L3_语义拓扑层', 'L4_动态补充层'};
params.layer_dependency = [0 0 0 0; 1 0 0 0; 0 1 0 0; 0 0 1 0];

params.vehicle_count = 30;          % 少量车辆
params.time_slot_total = 5;         % 5个时间片
params.vehicle_speed_mean = 60;
params.vehicle_speed_std = 15;
params.turn_prob = [0.2, 0.6, 0.2];

params.RSU_cache_capacity = 150;    % 增加容量
params.tile_size = [1, 2, 3, 4];
params.bandwidth = 100;

% 成本与收益参数（调整后）
params.cloud_download_cost = 20;
params.cache_cost = 0.5;
params.tile_reward = 10;

params.prob_smoothing = 0.1;
params.max_flow_algorithm = 'dinic';
params.INF = 1e9;

% 初始化
RSUs = initialize_RSUs(params);
vehicles = initialize_vehicles(params);
tiles = initialize_tiles(params);
dependency_matrix = build_dependency_matrix(params, tiles);
cache_state = initialize_cache_state(params, RSUs, tiles);
traffic_engine = initialize_traffic_engine(params);

% 将 RSUs 和 vehicles 存入 params 以便其他函数访问
params.RSUs = RSUs;
params.vehicles = vehicles;

% 存储结果
hit_rates = struct();
hit_rates.MWC = zeros(1, params.time_slot_total);
hit_rates.LRU = zeros(1, params.time_slot_total);
hit_rates.FIFO = zeros(1, params.time_slot_total);
hit_rates.Random = zeros(1, params.time_slot_total);
hit_rates.MAMAB = zeros(1, params.time_slot_total);

for t = 1:params.time_slot_total
    fprintf('时间片 %d/%d...\n', t, params.time_slot_total);

    % 交通流仿真
    [vehicles, traffic_engine] = update_traffic(params, vehicles, traffic_engine, t);
    params.vehicles = vehicles;

    % 生成请求
    requests = generate_requests(params, vehicles, tiles, t);

    % 概率计算
    download_prob = calculate_download_probability(params, vehicles, RSUs, tiles, t);

    % 净收益
    net_profit = calculate_net_profit(params, download_prob, tiles, t);

    % MWC算法
    [B_MWC, max_utility] = MWC_algorithm(params, net_profit, dependency_matrix);
    B_final = capacity_constraint_algorithm(params, B_MWC, net_profit, tiles, RSUs, dependency_matrix);
    cache_state = update_cache_state(params, cache_state, B_final, tiles, RSUs);

    % HLR-Cache命中率
    [hit_rate, total_delay, total_utility] = process_requests(params, requests, cache_state, RSUs, tiles, t);
    hit_rates.MWC(t) = hit_rate;

    % 对比算法
    comparison_results = evaluate_comparison_algorithms(params, requests, cache_state, RSUs, tiles, t);
    hit_rates.LRU(t) = comparison_results.LRU.hit_rate;
    hit_rates.FIFO(t) = comparison_results.FIFO.hit_rate;
    hit_rates.Random(t) = comparison_results.Random.hit_rate;
    hit_rates.MAMAB(t) = comparison_results.MAMAB.hit_rate;
end

% 输出平均命中率
fprintf('\n=========== 平均命中率 ===========\n');
fprintf('MWC算法: %.2f%%\n', mean(hit_rates.MWC)*100);
fprintf('LRU算法: %.2f%%\n', mean(hit_rates.LRU)*100);
fprintf('FIFO算法: %.2f%%\n', mean(hit_rates.FIFO)*100);
fprintf('Random算法: %.2f%%\n', mean(hit_rates.Random)*100);
fprintf('MAMAB算法: %.2f%%\n', mean(hit_rates.MAMAB)*100);

% 判断是否MWC最优
if mean(hit_rates.MWC) > mean(hit_rates.LRU) && mean(hit_rates.MWC) > mean(hit_rates.FIFO) && mean(hit_rates.MWC) > mean(hit_rates.Random) && mean(hit_rates.MWC) > mean(hit_rates.MAMAB)
    fprintf('✓ MWC算法命中率最优！\n');
else
    fprintf('✗ MWC算法未达到最优。\n');
end

% 输出效用比较（总效用）
fprintf('\n=========== 总效用比较 ===========\n');
% 需要从结果中提取效用，但简化处理
fprintf('MWC算法总效用: %.2f (来自最后一个时间片)\n', total_utility);
% 对比算法的效用未存储，暂时跳过