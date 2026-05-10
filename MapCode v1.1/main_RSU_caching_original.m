%% 分层高精地图 RSU 缓存 Matlab 实验主脚本
% 基于论文第1-3章，实现分层高精地图 RSU 预测性缓存完整流程
% 作者：Matlab 代码生成
% 日期：2026-04-07

clear all; close all; clc;
warning('off', 'all'); % 关闭警告，使输出更清晰

fprintf('====================================================================\n');
fprintf('分层高精地图 RSU 缓存仿真实验\n');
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
params.RSU_cache_capacity = 200;     % RSU 缓存容量 C_RSU（按瓦片大小归一化）
params.tile_size = [1, 2, 3, 4];     % 各层级瓦片大小（相对值）
params.bandwidth = 100;              % 带宽（Mbps）

% 1.5 成本与收益参数
params.cloud_download_cost = 40;     % 云端下载成本 C_cloud
params.cache_cost = 0.1;             % 缓存成本 C_cache
params.tile_reward = 30;             % 瓦片下载收益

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

% 调用初始化函数（在 initialize_system.m 中）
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
    [hit_rate, total_delay, total_utility] = process_requests(params, requests, cache_state, RSUs, tiles, t);

    % 3.9 对比算法性能评估
    [comparison_results] = evaluate_comparison_algorithms(params, requests, cache_state, RSUs, tiles, t);

    % 3.10 记录结果
    results = record_results(results, t, hit_rate, total_delay, total_utility, ...
                             comparison_results, B_final, cache_state);

    % 进度显示
    if mod(t, 10) == 0
        fprintf('    进度：%d%%，当前命中率：%.2f%%\n', round(t/params.time_slot_total*100), hit_rate*100);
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

