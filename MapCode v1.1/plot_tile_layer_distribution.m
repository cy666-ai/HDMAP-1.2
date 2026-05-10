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
