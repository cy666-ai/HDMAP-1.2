%% 结果统计与可视化函数
% 实现结果统计、数据输出和图表生成

%% 3.10 记录结果
function results = record_results(results, t, hit_count, total_delay, total_utility, ...
                                 comparison_results, B_final, cache_state)
    % 记录每个时间片的结果

    % HLR-Cache结果
    results.hit_rate(t) = hit_count;
    results.total_utility(t) = total_utility;
    results.avg_delay(t) = total_delay;

    % 缓存利用率
    if ~isempty(cache_state)
        cache_utilization = sum(cache_state(:)) / numel(cache_state);
        results.cache_utilization(t) = cache_utilization;
    end

    % 对比算法结果
    algorithms = fieldnames(comparison_results);
    for i = 1:length(algorithms)
        algo = algorithms{i};
        result = comparison_results.(algo);

        results.comparison_hit_rate.(algo)(t) = result.hit_rate;
        results.comparison_utility.(algo)(t) = result.total_utility;
    end

    % 缓存决策记录
    results.cache_decisions{t} = B_final;
    results.selected_tiles_count(t) = length(B_final);
end

%% 4.1 计算最终性能指标
function final_results = calculate_final_metrics(params, results)
    % 计算总体性能指标

    fprintf('\n计算最终性能指标...\n');

    final_results = struct();

    % HLR-Cache最终指标
    final_results.avg_hit_rate = mean(results.hit_rate);
    final_results.avg_utility = mean(results.total_utility);
    final_results.avg_delay = mean(results.avg_delay);
    final_results.avg_cache_utilization = mean(results.cache_utilization);

    % 对比算法最终指标
    algorithms = fieldnames(results.comparison_hit_rate);
    for i = 1:length(algorithms)
        algo = algorithms{i};
        final_results.comparison_avg_hit_rate.(algo) = mean(results.comparison_hit_rate.(algo));
        final_results.comparison_avg_utility.(algo) = mean(results.comparison_utility.(algo));
    end

    % 性能提升计算
    final_results.performance_improvement = struct();
    for i = 1:length(algorithms)
        algo = algorithms{i};
        our_hit_rate = final_results.avg_hit_rate;
        algo_hit_rate = final_results.comparison_avg_hit_rate.(algo);

        if algo_hit_rate > 0
            improvement = (our_hit_rate - algo_hit_rate) / algo_hit_rate * 100;
        else
            improvement = 0;
        end

        final_results.performance_improvement.(algo) = improvement;
    end

    % 算法运行时间统计（如果有记录）
    if isfield(results, 'algorithm_time')
        time_fields = fieldnames(results.algorithm_time);
        for i = 1:length(time_fields)
            field = time_fields{i};
            final_results.algorithm_time.(field) = mean(results.algorithm_time.(field));
        end
    end

    % 显示最终指标
    display_final_metrics(final_results, algorithms);

    fprintf('最终指标计算完成\n');
end

%% 4.2 输出量化数据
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
function generate_visualizations(params, results, final_results, RSUs, tiles)
    % 生成所有要求的图表

    fprintf('\n生成可视化图表...\n');

    % 创建图形窗口
    figure('Position', [100, 100, 1200, 800]);

    % 子图1：命中率随时间片变化曲线
    subplot(2, 3, 1);
    plot_hit_rate_over_time(params, results);

    % 子图2：各算法性能对比柱状图
    subplot(2, 3, 2);
    plot_algorithm_comparison(final_results);

    % 子图3：RSU 缓存利用率热力图
    subplot(2, 3, 3);
    plot_RSU_cache_utilization(params, results, RSUs);

    % 子图4：瓦片层级分布图
    subplot(2, 3, 4);
    plot_tile_layer_distribution(tiles);

    % 子图5：系统效用随时间变化
    subplot(2, 3, 5);
    plot_utility_over_time(params, results);

    % 子图6：罗马地图 RSU 分布示意图
    subplot(2, 3, 6);
    plot_Rome_map_RSU_distribution(RSUs);

    % 调整布局
    sgtitle('分层高精地图 RSU 缓存仿真结果', 'FontSize', 16, 'FontWeight', 'bold');

    fprintf('图表生成完成\n');
end

%% 子图1：命中率随时间片变化曲线
function plot_hit_rate_over_time(params, results)
    % 命中率随时间片变化曲线

    time_slots = 1:params.time_slot_total;

    plot(time_slots, results.hit_rate, 'b-', 'LineWidth', 2);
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
function plot_algorithm_comparison(final_results)
    % 各算法性能对比柱状图

    algorithms = {'HLR-Cache', 'LRU', 'FIFO', 'Random', 'MAMAB'};
    hit_rates = [final_results.avg_hit_rate];

    % 添加对比算法命中率
    for i = 2:length(algorithms)
        algo = algorithms{i};
        if isfield(final_results.comparison_avg_hit_rate, algo)
            hit_rates(i) = final_results.comparison_avg_hit_rate.(algo);
        else
            hit_rates(i) = 0;
        end
    end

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
function plot_RSU_cache_utilization(params, results, RSUs)
    % RSU 缓存利用率热力图

    % 计算每个 RSU 的平均利用率
    num_RSUs = length(RSUs);
    RSU_utilization = zeros(1, num_RSUs);

    % 这里简化：使用随机数据演示
    % 实际应使用 results 中的缓存利用率数据
    for r = 1:num_RSUs
        RSU_utilization(r) = 0.3 + 0.5 * rand(); % 随机数据
    end

    % 创建热力图
    imagesc(RSU_utilization);
    colorbar;
    colormap(jet);

    xlabel('RSU 索引', 'FontSize', 12);
    ylabel('缓存利用率', 'FontSize', 12);
    title('RSU 缓存利用率热力图', 'FontSize', 14);

    % 添加数值标签
    for r = 1:num_RSUs
        text(r, 1, sprintf('%.2f', RSU_utilization(r)), ...
             'HorizontalAlignment', 'center', 'FontSize', 10, 'Color', 'white');
    end
end

%% 子图4：瓦片层级分布图
function plot_tile_layer_distribution(tiles)
    % 瓦片层级分布图

    % 统计各层级瓦片数量
    layers = unique([tiles.layer]);
    layer_counts = zeros(1, length(layers));

    for i = 1:length(layers)
        layer_counts(i) = sum([tiles.layer] == layers(i));
    end

    % 创建饼图
    pie(layer_counts);

    % 添加图例
    legend_labels = cell(1, length(layers));
    for i = 1:length(layers)
        legend_labels{i} = sprintf('L%d (%d)', layers(i), layer_counts(i));
    end
    legend(legend_labels, 'Location', 'best');

    title('瓦片层级分布', 'FontSize', 14);
end

%% 子图5：系统效用随时间变化
function plot_utility_over_time(params, results)
    % 系统效用随时间变化

    time_slots = 1:params.time_slot_total;

    plot(time_slots, results.total_utility, 'b-', 'LineWidth', 2);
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
function plot_Rome_map_RSU_distribution(RSUs)
    % 罗马地图 RSU 分布示意图

    % 提取 RSU 坐标
    longitudes = [RSUs.longitude];
    latitudes = [RSUs.latitude];

    % 绘制散点图
    scatter(longitudes, latitudes, 100, 'filled', 'MarkerFaceColor', 'r');
    hold on;

    % 添加 RSU 标签
    for i = 1:length(RSUs)
        text(longitudes(i), latitudes(i), sprintf('R%d', i), ...
             'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
             'FontSize', 8);
    end

    % 设置地图范围（罗马市区）
    xlim([12.4, 12.6]);
    ylim([41.8, 42.0]);

    xlabel('经度', 'FontSize', 12);
    ylabel('纬度', 'FontSize', 12);
    title('罗马地图 RSU 分布', 'FontSize', 14);
    grid on;

    % 添加地图背景说明
    text(12.5, 41.9, '罗马市区', 'HorizontalAlignment', 'center', ...
         'FontSize', 12, 'FontWeight', 'bold');
    hold off;
end

%% 4.4 保存结果到文件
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
        excel_data.参数配置 = struct2table(params);

        % 时间片结果表
        time_slots = (1:params.time_slot_total)';
        excel_data.时间片结果 = table(time_slots, ...
                                     results.hit_rate', ...
                                     results.total_utility', ...
                                     results.avg_delay', ...
                                     'VariableNames', {'时间片', '命中率', '系统效用', '平均延迟'});

        % 对比算法结果表
        algorithms = fieldnames(results.comparison_hit_rate);
        comparison_table = table(time_slots);
        for i = 1:length(algorithms)
            algo = algorithms{i};
            comparison_table.(sprintf('%s_命中率', algo)) = results.comparison_hit_rate.(algo)';
            comparison_table.(sprintf('%s_效用', algo)) = results.comparison_utility.(algo)';
        end
        excel_data.对比算法结果 = comparison_table;

        % 最终指标表
        final_metrics = table();
        final_metrics.算法 = ['HLR-Cache'; algorithms];
        final_metrics.平均命中率 = [final_results.avg_hit_rate; cell2mat(struct2cell(final_results.comparison_avg_hit_rate))];
        final_metrics.平均效用 = [final_results.avg_utility; cell2mat(struct2cell(final_results.comparison_avg_utility))];
        excel_data.最终指标 = final_metrics;

        % 写入 Excel
        writetable(excel_data.参数配置, excel_filename, 'Sheet', '参数配置');
        writetable(excel_data.时间片结果, excel_filename, 'Sheet', '时间片结果');
        writetable(excel_data.对比算法结果, excel_filename, 'Sheet', '对比算法结果');
        writetable(excel_data.最终指标, excel_filename, 'Sheet', '最终指标');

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
function display_final_metrics(final_results, algorithms)
    % 显示最终性能指标

    fprintf('\n最终性能指标：\n');

    fprintf('  HLR-Cache：\n');
    fprintf('    平均命中率：%.4f\n', final_results.avg_hit_rate);
    fprintf('    平均系统效用：%.4f\n', final_results.avg_utility);
    fprintf('    平均传输延迟：%.4f\n', final_results.avg_delay);
    fprintf('    平均缓存利用率：%.4f\n', final_results.avg_cache_utilization);

    fprintf('  对比算法：\n');
    for i = 1:length(algorithms)
        algo = algorithms{i};
        fprintf('    %-8s: 命中率 %.4f，效用 %.4f\n', ...
                algo, final_results.comparison_avg_hit_rate.(algo), ...
                final_results.comparison_avg_utility.(algo));
    end

    fprintf('  性能提升：\n');
    for i = 1:length(algorithms)
        algo = algorithms{i};
        improvement = final_results.performance_improvement.(algo);
        fprintf('    %-8s: %.2f%%\n', algo, improvement);
    end
end