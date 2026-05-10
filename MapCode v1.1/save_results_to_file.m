function save_results_to_file(params, results, final_results)
    % 保存结果到 .mat 文件和 Excel 文件

    fprintf('\n保存结果到文件...\n');

    % 生成文件名（带时间戳）
    timestamp = datestr(now, 'yyyy-mm-dd_HH-MM-SS');
    mat_filename = sprintf('RSU_caching_results_%s.mat', timestamp);
    excel_filename = sprintf('RSU_caching_results_%s.xlsx', timestamp);

    % 保存到 .mat 文件
    save(mat_filename, 'params', 'results', 'final_results');
    fprintf('  结果已保存到 MAT 文件：%s\n', mat_filename);

    % 保存到 Excel 文件
    try
        % 创建 Excel 文件
        excel_data = struct();

        % 参数表
        excel_data.Parameters = struct2table(params);

        % 时间片结果表
        time_slots = (1:params.time_slot_total)';
        excel_data.TimeSlotResults = table(time_slots, ...
                                     results.hit_rate', ...
                                     results.total_utility', ...
                                     results.avg_delay', ...
                                     'VariableNames', {'TimeSlot', 'HitRate', 'SystemUtility', 'AverageDelay'});

        % 对比算法结果表
        algorithms = fieldnames(results.comparison_hit_rate);
        comparison_table = table(time_slots);
        for i = 1:length(algorithms)
            algo = algorithms{i};
            comparison_table.(sprintf('%s_HitRate', algo)) = results.comparison_hit_rate.(algo)';
            comparison_table.(sprintf('%s_Utility', algo)) = results.comparison_utility.(algo)';
        end
        excel_data.ComparisonResults = comparison_table;

        % 最终指标表
        final_metrics = table();
        final_metrics.Algorithm = ['HLR-Cache'; algorithms];
        final_metrics.AverageHitRate = [final_results.avg_hit_rate; cell2mat(struct2cell(final_results.comparison_avg_hit_rate))];
        final_metrics.AverageUtility = [final_results.avg_utility; cell2mat(struct2cell(final_results.comparison_avg_utility))];
        excel_data.FinalMetrics = final_metrics;

        % 写入 Excel
        writetable(excel_data.Parameters, excel_filename, 'Sheet', 'Parameters');
        writetable(excel_data.TimeSlotResults, excel_filename, 'Sheet', 'TimeSlotResults');
        writetable(excel_data.ComparisonResults, excel_filename, 'Sheet', 'ComparisonResults');
        writetable(excel_data.FinalMetrics, excel_filename, 'Sheet', 'FinalMetrics');

        fprintf('  结果已保存到 Excel 文件：%s\n', excel_filename);
    catch
        fprintf('  警告：Excel 文件保存失败，仅保存 MAT 文件\n');
    end

    % 保存可视化图表
    fig_filename = sprintf('RSU_caching_plots_%s.fig', timestamp);
    savefig(fig_filename);
    fprintf('  图表已保存到 FIG 文件：%s\n', fig_filename);

    % 保存为 PNG 图片
    png_filename = sprintf('RSU_caching_plots_%s.png', timestamp);
    saveas(gcf, png_filename);
    fprintf('  图表已保存到 PNG 文件：%s\n', png_filename);

    fprintf('结果保存完成\n');
end

%% 辅助函数：显示最终指标
