function display_final_metrics(final_results, algorithms)
    % 显示最终性能指标

    fprintf('\n最终性能指标：\n');

    fprintf('  HLR-Cache：\n');
    fprintf('    平均命中率：%.4f\n', final_results.avg_hit_rate);
    fprintf('    平均系统效用：%.4f\n', final_results.avg_utility);
    fprintf('    平均传输延迟：%.4f\n', final_results.avg_delay);
    fprintf('    平均缓存利用率：%.4f\n', final_results.avg_cache_utilization);

end