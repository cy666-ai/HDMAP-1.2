function B_final = prune_RSU_tiles(params, B_final, RSU_tiles, RSU_id, ...
                                   net_profit, tiles, RSUs)
    % 削减超容量 RSU 的瓦片，按效用密度降序贪婪选择

    fprintf('        对 RSU %d 执行贪婪削减...\n', RSU_id);

    % 提取该 RSU 的瓦片信息
    tile_indices = RSU_tiles;
    tile_sizes = [tiles(tile_indices).size];
    tile_profits = net_profit(tile_indices);

    % 计算效用密度
    utility_density = tile_profits ./ tile_sizes;

    % 按效用密度降序排序
    [sorted_density, sort_order] = sort(utility_density, 'descend');
    sorted_indices = tile_indices(sort_order);
    sorted_sizes = tile_sizes(sort_order);

    % 贪婪选择直到容量限制
    capacity = RSUs(RSU_id).capacity;
    selected_indices = [];
    total_selected_size = 0;

    for i = 1:length(sorted_indices)
        tile_idx = sorted_indices(i);
        tile_size = sorted_sizes(i);

        if total_selected_size + tile_size <= capacity
            selected_indices = [selected_indices, tile_idx];
            total_selected_size = total_selected_size + tile_size;
        else
            % 跳过该瓦片（容量不足）
            fprintf('          跳过瓦片 %d（大小 %d，密度 %.4f）\n', ...
                    tile_idx, tile_size, sorted_density(i));
        end
    end

    % 从 B_final 中移除未选中的瓦片
    removed_indices = setdiff(tile_indices, selected_indices);
    B_final = setdiff(B_final, removed_indices);

    fprintf('          原始 %d 瓦片，选中 %d 瓦片，移除 %d 瓦片\n', ...
            length(tile_indices), length(selected_indices), length(removed_indices));
    fprintf('          总大小：%d -> %d（容量：%d）\n', ...
            sum(tile_sizes), total_selected_size, capacity);
end

%% 查找依赖违规
