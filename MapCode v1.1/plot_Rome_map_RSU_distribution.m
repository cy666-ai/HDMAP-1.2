function plot_Rome_map_RSU_distribution(RSUs)
    % 罗马地图 RSU 分布示意图（带道路连接）

    % 检查是否有平面坐标字段
    if isfield(RSUs, 'x_m') && isfield(RSUs, 'y_m')
        % 使用平面坐标（米）
        x_coords = [RSUs.x_m];
        y_coords = [RSUs.y_m];
        x_label = '东向坐标（米）';
        y_label = '北向坐标（米）';

        % 设置合适的坐标轴范围，使分布美观
        x_margin = max(50, (max(x_coords) - min(x_coords)) * 0.1);
        y_margin = max(50, (max(y_coords) - min(y_coords)) * 0.1);
        x_lim = [min(x_coords)-x_margin, max(x_coords)+x_margin];
        y_lim = [min(y_coords)-y_margin, max(y_coords)+y_margin];
    else
        % 使用经纬度坐标
        x_coords = [RSUs.longitude];
        y_coords = [RSUs.latitude];
        x_label = '经度';
        y_label = '纬度';

        % 设置地图范围（罗马市区）
        x_lim = [12.4, 12.6];
        y_lim = [41.8, 42.0];
    end

    % 绘制散点图
    scatter(x_coords, y_coords, 100, 'filled', 'MarkerFaceColor', 'r');
    hold on;

    % 绘制 RSU 之间的连接线（模拟道路）
    if isfield(RSUs, 'neighbors')
        % 收集所有连接对，避免重复绘制
        drawn_pairs = [];
        for i = 1:length(RSUs)
            if ~isempty(RSUs(i).neighbors)
                for j = RSUs(i).neighbors
                    % 确保只绘制一次
                    if j > i && ismember(j, RSUs(i).neighbors)
                        % 检查是否已绘制
                        pair = sort([i, j]);
                        if ~ismember(pair, drawn_pairs, 'rows')
                            plot([x_coords(i), x_coords(j)], [y_coords(i), y_coords(j)], ...
                                 'k-', 'LineWidth', 1.5, 'Color', [0.5, 0.5, 0.5]);
                            drawn_pairs = [drawn_pairs; pair];
                        end
                    end
                end
            end
        end
        fprintf('  绘制了 %d 条道路连接\n', size(drawn_pairs, 1));
    end

    % 添加 RSU 标签
    for i = 1:length(RSUs)
        text(x_coords(i), y_coords(i), sprintf('R%d', i), ...
             'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
             'FontSize', 8, 'FontWeight', 'bold');
    end

    % 设置坐标轴
    xlim(x_lim);
    ylim(y_lim);
    xlabel(x_label, 'FontSize', 12);
    ylabel(y_label, 'FontSize', 12);
    title('罗马市区 RSU 分布与道路网络', 'FontSize', 14);
    grid on;

    % 添加比例尺说明（如果是平面坐标）
    if isfield(RSUs, 'x_m') && isfield(RSUs, 'y_m')
        % 在右下角添加比例尺
        x_range = x_lim(2) - x_lim(1);
        y_range = y_lim(2) - y_lim(1);
        scale_x = x_lim(1) + 0.05 * x_range;
        scale_y = y_lim(1) + 0.05 * y_range;
        text(scale_x, scale_y, sprintf('比例: 1:%.0f', x_range/500), ...
             'FontSize', 10, 'BackgroundColor', 'white');
    end

    % 添加地图背景说明
    if isfield(RSUs, 'x_m') && isfield(RSUs, 'y_m')
        text(mean(x_lim), mean(y_lim), '罗马市区道路网络', ...
             'HorizontalAlignment', 'center', 'FontSize', 12, 'FontWeight', 'bold');
    else
        text(mean(x_lim), mean(y_lim), '罗马市区', ...
             'HorizontalAlignment', 'center', 'FontSize', 12, 'FontWeight', 'bold');
    end

    hold off;

    % 设置等比例坐标轴，使图形不变形
    axis equal;
end

%% 4.4 保存结果到文件
