function plot_hit_rate_over_time(params, results)
    % 命中率随时间片变化曲线

    time_slots = 1:params.time_slot_total;

    plot(time_slots, results.hit_rate, 'Color', [0, 0.447, 0.741], 'LineWidth', 2.5);
    hold on;

    % 对比算法曲线
    algorithms = fieldnames(results.comparison_hit_rate);
    colors = {'r--', 'g--', 'm--', 'c--'};
    legends = {'HLR-Cache'};

    for i = 1:length(algorithms)
        algo = algorithms{i};
        if i <= length(colors)
            plot(time_slots, results.comparison_hit_rate.(algo), colors{i}, 'LineWidth', 1.5);
            legends{end+1} = algo;
        end
    end

    xlabel('时间片', 'FontSize', 12);
    ylabel('命中率', 'FontSize', 12);
    title('命中率随时间片变化', 'FontSize', 14);
    legend(legends, 'Location', 'best');
    grid on;
    hold off;
end

%% 子图2：各算法性能对比柱状图
