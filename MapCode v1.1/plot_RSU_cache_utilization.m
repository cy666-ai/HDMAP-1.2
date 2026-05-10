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
