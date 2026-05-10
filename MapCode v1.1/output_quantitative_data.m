function output_quantitative_data(params, final_results)
    % 输出量化数据到控制台

    fprintf('\n====================================================================\n');
    fprintf('量化数据输出\n');
    fprintf('====================================================================\n');

    % HLR-Cache结果
    fprintf('\nHLR-Cache（预测性缓存）结果：\n');
    fprintf('  平均命中率：%.4f\n', final_results.avg_hit_rate);
    fprintf('  平均系统效用：%.4f\n', final_results.avg_utility);
    fprintf('  平均传输延迟：%.4f\n', final_results.avg_delay);
    fprintf('  平均缓存利用率：%.4f\n', final_results.avg_cache_utilization);

    % 对比算法结果
    fprintf('\n对比算法结果：\n');
    algorithms = fieldnames(final_results.comparison_avg_hit_rate);
    for i = 1:length(algorithms)
        algo = algorithms{i};
        fprintf('  %-8s: 命中率 %.4f，效用 %.4f\n', ...
                algo, final_results.comparison_avg_hit_rate.(algo), ...
                final_results.comparison_avg_utility.(algo));
    end

    % 性能提升
    fprintf('\n性能提升（与对比算法相比）：\n');
    for i = 1:length(algorithms)
        algo = algorithms{i};
        improvement = final_results.performance_improvement.(algo);
        fprintf('  %-8s: %.2f%% 命中率提升\n', algo, improvement);
    end

    % 算法运行时间
    if isfield(final_results, 'algorithm_time')
        fprintf('\n算法运行时间：\n');
        time_fields = fieldnames(final_results.algorithm_time);
        for i = 1:length(time_fields)
            field = time_fields{i};
            fprintf('  %-20s: %.4f 秒\n', field, final_results.algorithm_time.(field));
        end
    end

    % 参数配置
    fprintf('\n实验参数配置：\n');
    fprintf('  RSU数量：%d，车辆数量：%d，时间片：%d\n', ...
            params.RSU_count, params.vehicle_count, params.time_slot_total);
    fprintf('  缓存容量：%d，分层数：%d\n', params.RSU_cache_capacity, params.layer_count);
    fprintf('  瓦片收益：%d，缓存成本：%d，云端成本：%d\n', ...
            params.tile_reward, params.cache_cost, params.cloud_download_cost);

    fprintf('\n====================================================================\n');
end

%% 4.3 生成可视化图表
