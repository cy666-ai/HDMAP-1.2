function plot_algorithm_comparison(final_results)
    % 各算法性能对比柱状图

    algorithms = {'HLR-Cache'};
    hit_rates = [final_results.avg_hit_rate];

    % 创建柱状图
    bar(hit_rates, 'FaceColor', 'flat');
    colormap(parula(length(algorithms)));

    % 设置x轴标签
    set(gca, 'XTickLabel', algorithms, 'XTickLabelRotation', 45);

    % 添加数值标签
    for i = 1:length(hit_rates)
        text(i, hit_rates(i)+0.01, sprintf('%.3f', hit_rates(i)), ...
             'HorizontalAlignment', 'center', 'FontSize', 10);
    end

    ylabel('平均命中率', 'FontSize', 12);
    title('各算法性能对比', 'FontSize', 14);
    grid on;
end

%% 子图3：RSU 缓存利用率热力图
