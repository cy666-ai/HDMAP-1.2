function final_results = calculate_final_metrics(params, results)
    % 计算总体性能指标

    fprintf('\n计算最终性能指标...\n');

    final_results = struct();

    % HLR-Cache最终指标
    final_results.avg_hit_rate = mean(results.hit_rate);
    final_results.avg_utility = mean(results.total_utility);
    final_results.avg_delay = mean(results.avg_delay);
    final_results.avg_cache_utilization = mean(results.cache_utilization);


    % 算法运行时间统计（如果有记录）
    if isfield(results, 'algorithm_time')
        time_fields = fieldnames(results.algorithm_time);
        for i = 1:length(time_fields)
            field = time_fields{i};
            final_results.algorithm_time.(field) = mean(results.algorithm_time.(field));
        end
    end

    % 显示最终指标
    display_final_metrics(final_results, {});

    fprintf('最终指标计算完成\n');
end

%% 4.2 输出量化数据
