%% 测试脚本：验证代码语法正确性
% 此脚本用于验证所有函数文件的语法是否正确

clear all; close all; clc;

fprintf('开始语法检查...\n\n');

% 列出所有要检查的 .m 文件
files = {
    'main_RSU_caching.m',
    'initialize_system.m',
    'probability_calculation.m',
    'utility_calculation.m',
    'MWC_algorithm.m',
    'capacity_constraint_algorithm.m',
    'cache_scheduling.m',
    'comparison_algorithms.m',
    'results_visualization.m'
};

% 检查每个文件的语法
all_pass = true;
for i = 1:length(files)
    filename = files{i};

    fprintf('检查 %s... ', filename);

    try
        % 使用 mlint 检查语法（如果可用）
        if exist('mlint', 'file')
            [~, msgs] = mlint(filename, '-string');
            if isempty(msgs)
                fprintf('✓ 语法正确\n');
            else
                fprintf('⚠ 有警告：%s\n', msgs(1:min(50, length(msgs))));
                all_pass = false;
            end
        else
            % 尝试解析文件
            fid = fopen(filename, 'r');
            if fid == -1
                fprintf('✗ 无法打开文件\n');
                all_pass = false;
            else
                fclose(fid);
                fprintf('✓ 文件可读\n');
            end
        end
    catch ME
        fprintf('✗ 错误：%s\n', ME.message);
        all_pass = false;
    end
end

fprintf('\n');

if all_pass
    fprintf('所有文件语法检查通过！\n');
else
    fprintf('部分文件存在问题，请检查上述警告/错误。\n');
end

fprintf('\n运行简单仿真测试...\n');

% 尝试运行主函数（简化版）
try
    % 创建一个简化的参数结构
    test_params = struct();
    test_params.RSU_count = 5;  % 减少数量以加快测试
    test_params.vehicle_count = 10;
    test_params.time_slot_total = 5;
    test_params.RSU_radius = 500;
    test_params.map_block_count = 20;
    test_params.tile_per_block = 2;
    test_params.layer_count = 4;
    test_params.layer_names = {'L1','L2','L3','L4'};
    test_params.layer_dependency = [0 0 0 0; 1 0 0 0; 0 1 0 0; 0 0 1 0];
    test_params.vehicle_speed_mean = 60;
    test_params.vehicle_speed_std = 15;
    test_params.turn_prob = [0.2, 0.6, 0.2];
    test_params.RSU_cache_capacity = 50;
    test_params.tile_size = [1, 2, 3, 4];
    test_params.bandwidth = 100;
    test_params.cloud_download_cost = 10;
    test_params.cache_cost = 1;
    test_params.tile_reward = 5;
    test_params.prob_smoothing = 0.1;
    test_params.max_flow_algorithm = 'dinic';
    test_params.INF = 1e9;

    fprintf('  初始化系统...\n');
    RSUs = initialize_RSUs(test_params);
    vehicles = initialize_vehicles(test_params);
    tiles = initialize_tiles(test_params);
    dependency_matrix = build_dependency_matrix(test_params, tiles);

    fprintf('  完成！生成 %d RSUs, %d 车辆, %d 瓦片\n', ...
            length(RSUs), length(vehicles), length(tiles));

    fprintf('  测试单个时间片...\n');

    % 测试一个时间片
    t = 1;
    [vehicles, traffic_engine] = update_traffic(test_params, vehicles, [], t);
    requests = generate_requests(test_params, vehicles, tiles, t);

    fprintf('  生成 %d 个请求\n', length(requests));

    % 测试概率计算
    download_prob = calculate_download_probability(test_params, vehicles, RSUs, tiles, t);
    fprintf('  概率矩阵大小：%d×%d\n', size(download_prob,2), size(download_prob,3));

    % 测试效用计算
    net_profit = calculate_net_profit(test_params, download_prob, tiles, t);
    fprintf('  净收益数组大小：%d\n', length(net_profit));

    fprintf('\n测试通过！代码基本可运行。\n');
    fprintf('注意：完整仿真可能需要较长时间，建议使用默认参数运行 main_RSU_caching.m\n');

catch ME
    fprintf('测试失败：%s\n', ME.message);
    fprintf('错误堆栈：\n');
    for k = 1:length(ME.stack)
        fprintf('  %s (%d)\n', ME.stack(k).name, ME.stack(k).line);
    end
end