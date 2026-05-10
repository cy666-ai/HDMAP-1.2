function plot_utility_over_time(params, results)
    % 系统效用随时间变化

    time_slots = 1:params.time_slot_total;

    plot(time_slots, results.total_utility, 'Color', [0, 0.447, 0.741], 'LineWidth', 2.5);
    hold on;

    % 对比算法曲线
    algorithms = fieldnames(results.comparison_utility);
    colors = {'r--', 'g--', 'm--', 'c--'};
    legends = {'HLR-Cache'};

    for i = 1:length(algorithms)
        algo = algorithms{i};
        if i <= length(colors)
            plot(time_slots, results.comparison_utility.(algo), colors{i}, 'LineWidth', 1.5);
            legends{end+1} = algo;
        end
    end

    xlabel('时间片', 'FontSize', 12);
    ylabel('系统效用', 'FontSize', 12);
    title('系统效用随时间变化', 'FontSize', 14);
    legend(legends, 'Location', 'best');
    grid on;
    hold off;
end

%% 子图6：罗马地图 RSU 分布示意图
