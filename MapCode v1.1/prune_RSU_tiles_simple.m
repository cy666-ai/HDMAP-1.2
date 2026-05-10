function B_final = prune_RSU_tiles_simple(B_final, RSU_tiles_indices, RSU_id, net_profit, tiles, RSUs)
    % 简化削减策略

    % 计算效用密度
    utility_density = zeros(1, length(RSU_tiles_indices));
    for i = 1:length(RSU_tiles_indices)
        tile_idx = RSU_tiles_indices(i);
        utility_density(i) = net_profit(tile_idx) / tiles(tile_idx).size;
    end

    % 按效用密度降序排序
    [~, sort_order] = sort(utility_density, 'descend');
    sorted_indices = RSU_tiles_indices(sort_order);

    % 贪婪选择直到容量限制
    capacity = RSUs(RSU_id).capacity;
    selected_indices = [];
    total_selected_size = 0;

    for i = 1:length(sorted_indices)
        tile_idx = sorted_indices(i);
        tile_size = tiles(tile_idx).size;

        if total_selected_size + tile_size <= capacity
            selected_indices = [selected_indices, tile_idx];
            total_selected_size = total_selected_size + tile_size;
        end
    end

    % 从 B_final 中移除未选中的瓦片
    removed_indices = setdiff(RSU_tiles_indices, selected_indices);
    B_final = setdiff(B_final, removed_indices);
end

%% 简化依赖修正
