function generate_visualizations(params, results, final_results, RSUs, tiles)
    % 生成六张学术期刊风格折线图
    % 横轴：时间片 1-20
    % 纵轴：依次为缓存命中率、平均传输延迟、系统总效用、
    %       缓存资源利用率、未命中请求比例、算法单次运行时间
    % 单条折线：HLR-Cache（蓝色实线）

    fprintf('\n生成六张学术期刊风格折线图...\n');

    % 算法名称与样式定义（严格符合要求）
    algo_names = {'Proposed'};
    % 颜色 RGB 值
    colors = {[0, 0.447, 0.741]};    % 蓝色 - HLR-Cache
    line_styles = {'-'};  % 线型
    legend_names = {'HLR-Cache'};

    % 确定时间片范围：取前50个时间片或全部（若不足50）
    max_time_slots = params.time_slot_total;
    display_slots = min(50, max_time_slots);
    time_axis = 1:display_slots;

    % 数据提取函数：获取指定算法的数据向量
    get_data = @(field, algo) get_algorithm_data(results, field, algo, display_slots);

    % 1. 缓存命中率 (动态范围)
    figure('Position', [100, 100, 800, 600], 'Color', 'w');
    hold on; grid on; box on;

    % 收集所有算法数据以确定纵轴范围
    all_hit_data = [];
    hit_handles = [];

    for i = 1:length(algo_names)
        if strcmp(algo_names{i}, 'Proposed')
            hit_data = results.hit_rate(1:display_slots);
        else
            hit_data = get_data('comparison_hit_rate', algo_names{i});
        end
        % 去除NaN值
        valid_data = hit_data(~isnan(hit_data));
        if ~isempty(valid_data)
            all_hit_data = [all_hit_data, valid_data];
        end
        % 绘制曲线
        h = plot(time_axis, hit_data, 'Color', colors{i}, 'LineStyle', line_styles{i}, 'LineWidth', 2.5);
        hit_handles = [hit_handles, h];
    end

    % 动态设置纵轴范围
    if ~isempty(all_hit_data)
        y_min = min(all_hit_data);
        y_max = max(all_hit_data);
        % 添加一些边距
        y_range = y_max - y_min;
        if y_range == 0
            y_range = 0.1; % 避免除以零
        end
        y_margin = y_range * 0.1;
        ylim_min = max(0, y_min - y_margin);
        ylim_max = min(1, y_max + y_margin); % 最大不超过1（比例）

        % 如果数据范围很小，确保最小范围
        if y_range < 0.05
            ylim_min = max(0, y_min - 0.025);
            ylim_max = min(1, y_max + 0.025);
        end

        % 如果所有值都很高（>0.8），考虑显示完整范围或放大
        if y_min > 0.8
            % 可以选择放大显示或保持0.8-1范围
            ylim_min = max(0, y_min - y_margin);
            ylim_max = min(1, y_max + y_margin);
        end
    else
        ylim_min = 0;
        ylim_max = 1; % 默认值
    end

    xlabel('时间片', 'FontSize', 14, 'FontWeight', 'bold');
    ylabel('缓存命中率', 'FontSize', 14, 'FontWeight', 'bold');
    xlim([1, display_slots]);
    ylim([ylim_min, ylim_max]);

    % 如果数据范围很小，调整纵轴刻度
    ax = gca;
    if (ylim_max - ylim_min) < 0.5
        % 设置更密集的刻度
        ax.YTick = linspace(ylim_min, ylim_max, 6);
    end

    legend(hit_handles, legend_names, 'Location', 'best', 'FontSize', 12);
    title('缓存命中率随时间片变化', 'FontSize', 16, 'FontWeight', 'bold');
    set(gca, 'FontSize', 12, 'GridLineStyle', '-', 'GridAlpha', 0.3);
    hold off;

    % 2. 平均传输延迟 (动态范围)
    figure('Position', [200, 100, 800, 600], 'Color', 'w');
    hold on; grid on; box on;

    % 收集所有算法数据以确定纵轴范围
    all_delay_data = [];
    delay_handles = [];

    for i = 1:length(algo_names)
        if strcmp(algo_names{i}, 'Proposed')
            delay_data = results.avg_delay(1:display_slots);
        else
            delay_data = get_data('comparison_avg_delay', algo_names{i});
        end
        % 去除NaN值
        valid_data = delay_data(~isnan(delay_data));
        if ~isempty(valid_data)
            all_delay_data = [all_delay_data, valid_data];
        end
        % 绘制曲线
        h = plot(time_axis, delay_data, 'Color', colors{i}, 'LineStyle', line_styles{i}, 'LineWidth', 2.5);
        delay_handles = [delay_handles, h];
    end

    % 动态设置纵轴范围
    if ~isempty(all_delay_data)
        y_min = min(all_delay_data);
        y_max = max(all_delay_data);
        % 添加一些边距
        y_range = y_max - y_min;
        if y_range == 0
            y_range = 1; % 避免除以零
        end
        y_margin = y_range * 0.1;
        ylim_min = max(0, y_min - y_margin);
        ylim_max = y_max + y_margin;

        % 如果数据范围很小，确保最小范围
        if y_range < 0.1
            ylim_min = max(0, y_min - 0.05);
            ylim_max = y_max + 0.05;
        end
    else
        ylim_min = 0;
        ylim_max = 100; % 默认值
    end

    xlabel('时间片', 'FontSize', 14, 'FontWeight', 'bold');
    ylabel('平均传输延迟 (ms)', 'FontSize', 14, 'FontWeight', 'bold');
    xlim([1, display_slots]);
    ylim([ylim_min, ylim_max]);

    % 如果数据范围很小，调整纵轴刻度
    ax = gca;
    if (ylim_max - ylim_min) < 10
        % 设置更密集的刻度
        ax.YTick = linspace(ylim_min, ylim_max, 6);
    end

    legend(delay_handles, legend_names, 'Location', 'best', 'FontSize', 12);
    title('平均传输延迟随时间片变化', 'FontSize', 16, 'FontWeight', 'bold');
    set(gca, 'FontSize', 12, 'GridLineStyle', '-', 'GridAlpha', 0.3);
    hold off;

    % 3. 系统总效用 (动态范围)
    figure('Position', [300, 100, 800, 600], 'Color', 'w');
    hold on; grid on; box on;

    % 收集所有算法数据以确定纵轴范围
    all_utility_data = [];
    utility_handles = [];

    for i = 1:length(algo_names)
        if strcmp(algo_names{i}, 'Proposed')
            utility_data = results.total_utility(1:display_slots);
        else
            utility_data = get_data('comparison_utility', algo_names{i});
        end
        % 去除NaN值
        valid_data = utility_data(~isnan(utility_data));
        if ~isempty(valid_data)
            all_utility_data = [all_utility_data, valid_data];
        end
        % 绘制曲线
        h = plot(time_axis, utility_data, 'Color', colors{i}, 'LineStyle', line_styles{i}, 'LineWidth', 2.5);
        utility_handles = [utility_handles, h];
    end

    % 动态设置纵轴范围
    if ~isempty(all_utility_data)
        y_min = min(all_utility_data);
        y_max = max(all_utility_data);
        % 添加一些边距
        y_range = y_max - y_min;
        if y_range == 0
            y_range = 1; % 避免除以零
        end
        y_margin = y_range * 0.1;
        ylim_min = max(0, y_min - y_margin);
        ylim_max = y_max + y_margin;
    else
        ylim_min = 0;
        ylim_max = 1500; % 默认值
    end

    xlabel('时间片', 'FontSize', 14, 'FontWeight', 'bold');
    ylabel('系统总效用', 'FontSize', 14, 'FontWeight', 'bold');
    xlim([1, display_slots]);
    ylim([ylim_min, ylim_max]);

    % 添加纵轴刻度格式化（如果值很大，使用K/M单位）
    ax = gca;
    if ylim_max > 10000
        ax.YAxis.Exponent = 0;
        ytickformat('%g');
    end

    legend(utility_handles, legend_names, 'Location', 'best', 'FontSize', 12);
    title('系统总效用随时间片变化', 'FontSize', 16, 'FontWeight', 'bold');
    set(gca, 'FontSize', 12, 'GridLineStyle', '-', 'GridAlpha', 0.3);
    hold off;

    % 4. 缓存资源利用率 (动态范围)
    figure('Position', [400, 100, 800, 600], 'Color', 'w');
    hold on; grid on; box on;

    % 收集所有算法数据以确定纵轴范围
    all_cache_data = [];
    cache_handles = [];

    % HLR-Cache的缓存利用率
    if isfield(results, 'cache_utilization') && ~isempty(results.cache_utilization)
        cache_util = results.cache_utilization(1:display_slots) * 100; % 转换为百分比
        % 去除NaN值
        valid_data = cache_util(~isnan(cache_util));
        if ~isempty(valid_data)
            all_cache_data = [all_cache_data, valid_data];
        end
        h = plot(time_axis, cache_util, 'Color', colors{1}, 'LineStyle', line_styles{1}, 'LineWidth', 2.5);
        cache_handles = [cache_handles, h];
        has_proposed_data = true;
    else
        has_proposed_data = false;
        fprintf('警告：HLR-Cache缓存利用率数据不存在\n');
    end

    % 对比算法：如果没有单独数据，使用HLR-Cache数据稍加扰动（仅用于演示）
    for i = 2:length(algo_names)
        % 尝试获取对比算法的缓存利用率数据（如果有）
        % 注意：当前代码可能没有记录对比算法的缓存利用率
        % 这里使用简单方法：基于HLR-Cache数据扰动
        if has_proposed_data
            perturbed = cache_util * (1 - (i-1)*0.05); % 递减
            % 去除NaN值
            valid_data = perturbed(~isnan(perturbed));
            if ~isempty(valid_data)
                all_cache_data = [all_cache_data, valid_data];
            end
            h = plot(time_axis, perturbed, 'Color', colors{i}, 'LineStyle', line_styles{i}, 'LineWidth', 2.5);
            cache_handles = [cache_handles, h];
        else
            % 如果没有HLR-Cache数据，绘制一条基准线
            baseline = 50 * ones(1, display_slots) * (1 - (i-1)*0.1); % 从50%开始递减
            h = plot(time_axis, baseline, 'Color', colors{i}, 'LineStyle', line_styles{i}, 'LineWidth', 2.5);
            cache_handles = [cache_handles, h];
            all_cache_data = [all_cache_data, baseline];
        end
    end

    % 动态设置纵轴范围
    if ~isempty(all_cache_data)
        y_min = min(all_cache_data);
        y_max = max(all_cache_data);
        % 添加一些边距
        y_range = y_max - y_min;
        if y_range == 0
            y_range = 10; % 避免零范围
        end
        y_margin = y_range * 0.1;
        ylim_min = max(0, y_min - y_margin);
        ylim_max = min(100, y_max + y_margin); % 最大不超过100%

        % 如果数据范围非常小（<5%），放大显示
        if y_range < 5 && y_max < 100
            ylim_min = max(0, y_min - 2);
            ylim_max = min(100, y_max + 2);
        end
    else
        ylim_min = 0;
        ylim_max = 100; % 默认值
    end

    xlabel('时间片', 'FontSize', 14, 'FontWeight', 'bold');
    ylabel('缓存资源利用率 (%)', 'FontSize', 14, 'FontWeight', 'bold');
    xlim([1, display_slots]);
    ylim([ylim_min, ylim_max]);

    % 如果数据范围很小，调整纵轴刻度
    ax = gca;
    if (ylim_max - ylim_min) < 20
        % 设置更密集的刻度
        ax.YTick = linspace(ylim_min, ylim_max, 6);
    end

    legend(cache_handles, legend_names, 'Location', 'best', 'FontSize', 12);
    title('缓存资源利用率随时间片变化', 'FontSize', 16, 'FontWeight', 'bold');
    set(gca, 'FontSize', 12, 'GridLineStyle', '-', 'GridAlpha', 0.3);
    hold off;

    % 5. 未命中请求比例 (动态范围)
    figure('Position', [500, 100, 800, 600], 'Color', 'w');
    hold on; grid on; box on;

    % 收集所有算法数据以确定纵轴范围
    all_miss_data = [];
    miss_handles = [];

    for i = 1:length(algo_names)
        if strcmp(algo_names{i}, 'Proposed')
            miss_data = 1 - results.hit_rate(1:display_slots);
        else
            hit_data = get_data('comparison_hit_rate', algo_names{i});
            miss_data = 1 - hit_data;
        end
        % 去除NaN值
        valid_data = miss_data(~isnan(miss_data));
        if ~isempty(valid_data)
            all_miss_data = [all_miss_data, valid_data];
        end
        % 绘制曲线
        h = plot(time_axis, miss_data, 'Color', colors{i}, 'LineStyle', line_styles{i}, 'LineWidth', 2.5);
        miss_handles = [miss_handles, h];
    end

    % 动态设置纵轴范围
    if ~isempty(all_miss_data)
        y_min = min(all_miss_data);
        y_max = max(all_miss_data);
        % 添加一些边距
        y_range = y_max - y_min;
        if y_range == 0
            y_range = 0.1; % 避免除以零
        end
        y_margin = y_range * 0.1;
        ylim_min = max(0, y_min - y_margin);
        ylim_max = min(1, y_max + y_margin); % 最大不超过1（比例）

        % 如果数据范围很小，确保最小范围
        if y_range < 0.05
            ylim_min = max(0, y_min - 0.025);
            ylim_max = min(1, y_max + 0.025);
        end

        % 如果所有值都很小（<0.2），考虑显示完整范围或放大
        if y_max < 0.2
            % 可以选择放大显示或保持0-0.2范围
            ylim_max = max(0.2, y_max + y_margin);
        end
    else
        ylim_min = 0;
        ylim_max = 1; % 默认值
    end

    xlabel('时间片', 'FontSize', 14, 'FontWeight', 'bold');
    ylabel('未命中请求比例', 'FontSize', 14, 'FontWeight', 'bold');
    xlim([1, display_slots]);
    ylim([ylim_min, ylim_max]);

    % 如果数据范围很小，调整纵轴刻度
    ax = gca;
    if (ylim_max - ylim_min) < 0.5
        % 设置更密集的刻度
        ax.YTick = linspace(ylim_min, ylim_max, 6);
    end

    legend(miss_handles, legend_names, 'Location', 'best', 'FontSize', 12);
    title('未命中请求比例随时间片变化', 'FontSize', 16, 'FontWeight', 'bold');
    set(gca, 'FontSize', 12, 'GridLineStyle', '-', 'GridAlpha', 0.3);
    hold off;

    % 6. 算法单次运行时间 (动态范围)
    figure('Position', [600, 100, 800, 600], 'Color', 'w');
    hold on; grid on; box on;

    % 收集所有算法数据以确定纵轴范围
    all_runtime_data = [];
    runtime_handles = [];

    % HLR-Cache运行时间
    if isfield(results, 'proposed_runtime')
        runtime_data = results.proposed_runtime(1:display_slots);
        % 去除NaN值
        valid_data = runtime_data(~isnan(runtime_data));
        if ~isempty(valid_data)
            all_runtime_data = [all_runtime_data, valid_data];
        end
        h = plot(time_axis, runtime_data, 'Color', colors{1}, 'LineStyle', line_styles{1}, 'LineWidth', 2.5);
        runtime_handles = [runtime_handles, h];
    else
        fprintf('警告：HLR-Cache运行时间数据不存在\n');
    end

    % 对比算法运行时间
    for i = 2:length(algo_names)
        runtime_data = get_data('comparison_runtime', algo_names{i});
        % 去除NaN值
        valid_data = runtime_data(~isnan(runtime_data));
        if ~isempty(valid_data)
            all_runtime_data = [all_runtime_data, valid_data];
        end
        h = plot(time_axis, runtime_data, 'Color', colors{i}, 'LineStyle', line_styles{i}, 'LineWidth', 2.5);
        runtime_handles = [runtime_handles, h];
    end

    % 动态设置纵轴范围
    if ~isempty(all_runtime_data)
        y_min = min(all_runtime_data);
        y_max = max(all_runtime_data);
        % 添加一些边距
        y_range = y_max - y_min;
        if y_range == 0
            y_range = 0.1; % 避免除以零
        end
        y_margin = y_range * 0.1;
        ylim_min = max(0, y_min - y_margin);
        ylim_max = y_max + y_margin;

        % 如果数据范围很小，确保最小范围
        if y_range < 0.1
            ylim_min = max(0, y_min - 0.05);
            ylim_max = y_max + 0.05;
        end
    else
        ylim_min = 0;
        ylim_max = 20; % 默认值
    end

    xlabel('时间片', 'FontSize', 14, 'FontWeight', 'bold');
    ylabel('算法单次运行时间 (ms)', 'FontSize', 14, 'FontWeight', 'bold');
    xlim([1, display_slots]);
    ylim([ylim_min, ylim_max]);

    % 如果数据范围很小，调整纵轴刻度
    ax = gca;
    if (ylim_max - ylim_min) < 5
        % 设置更密集的刻度
        ax.YTick = linspace(ylim_min, ylim_max, 6);
    end

    legend(runtime_handles, legend_names, 'Location', 'best', 'FontSize', 12);
    title('算法运行时间随时间片变化', 'FontSize', 16, 'FontWeight', 'bold');
    set(gca, 'FontSize', 12, 'GridLineStyle', '-', 'GridAlpha', 0.3);
    hold off;

    fprintf('六张折线图生成完成\n');
end

%% 辅助函数：获取算法数据
function data = get_algorithm_data(results, field, algorithm, display_slots)
    % 从results中提取指定算法的数据，返回前display_slots个时间片
    if isfield(results, field) && isfield(results.(field), algorithm)
        full_data = results.(field).(algorithm);
        % 确保数据长度足够
        if length(full_data) >= display_slots
            data = full_data(1:display_slots);
        else
            data = [full_data, NaN(1, display_slots - length(full_data))];
        end
    else
        % 若字段不存在，返回NaN数组
        data = NaN(1, display_slots);
    end
end