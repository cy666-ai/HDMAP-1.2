function display_initialization_summary(params, RSUs, vehicles, tiles, dependency_matrix)
    % 显示初始化摘要信息
    fprintf('\n系统初始化摘要：\n');
    fprintf('  RSU数量：%d\n', length(RSUs));
    fprintf('  车辆数量：%d\n', length(vehicles));
    fprintf('  瓦片数量：%d\n', length(tiles));

    % 瓦片层级分布
    layer_counts = zeros(1, params.layer_count);
    for i = 1:length(tiles)
        layer_counts(tiles(i).layer) = layer_counts(tiles(i).layer) + 1;
    end

    fprintf('  瓦片层级分布：');
    for layer = 1:params.layer_count
        fprintf(' L%d:%d', layer, layer_counts(layer));
    end
    fprintf('\n');

    % 依赖关系统计
    num_dependencies = nnz(dependency_matrix);
    fprintf('  依赖关系数量：%d（平均每瓦片：%.2f）\n', ...
            num_dependencies, num_dependencies/length(tiles));

    % RSU 覆盖统计
    tiles_per_RSU = zeros(1, length(RSUs));
    for i = 1:length(tiles)
        RSU_id = tiles(i).RSU_id;
        if RSU_id > 0 && RSU_id <= length(RSUs)
            tiles_per_RSU(RSU_id) = tiles_per_RSU(RSU_id) + 1;
        end
    end

    fprintf('  RSU 瓦片覆盖：平均 %.1f，最小 %d，最大 %d\n', ...
            mean(tiles_per_RSU), min(tiles_per_RSU), max(tiles_per_RSU));
end