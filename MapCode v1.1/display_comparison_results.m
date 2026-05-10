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
