function results = initialize_results(params)
    % 初始化结果记录结构体
    fprintf('  初始化结果记录...\n');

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

    fprintf('    结果记录初始化完成\n');
end

%% 辅助函数：显示初始化摘要
