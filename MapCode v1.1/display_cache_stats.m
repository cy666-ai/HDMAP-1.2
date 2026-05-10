function display_cache_stats(cache_state, RSUs, tiles)
    % 显示缓存状态统计信息

    num_RSUs = size(cache_state, 1);
    num_tiles = size(cache_state, 2);

    fprintf('\n缓存状态统计：\n');

    % 整体统计
    cached_tiles_count = nnz(cache_state);
    fprintf('  总缓存瓦片数：%d/%d (%.1f%%)\n', ...
            cached_tiles_count, num_tiles, cached_tiles_count/num_tiles*100);

    % 按 RSU 统计
    fprintf('  按 RSU 统计：\n');
    for r = 1:min(5, num_RSUs) % 显示前5个 RSU
        cached_count = nnz(cache_state(r, :));
        if cached_count > 0
            total_size = RSUs(r).used_capacity;
            capacity = RSUs(r).capacity;
            utilization = total_size / capacity * 100;

            fprintf('    RSU %d: %d 瓦片，大小 %d/%d (%.1f%%)\n', ...
                    r, cached_count, total_size, capacity, utilization);
        end
    end

    % 按层级统计
    fprintf('  按层级统计：\n');
    for layer = 1:4
        layer_tiles = find([tiles.layer] == layer);
        cached_layer_tiles = sum(cache_state(:, layer_tiles), 'all');

        if ~isempty(layer_tiles)
            cache_rate = cached_layer_tiles / length(layer_tiles) * 100;
            fprintf('    L%d: %d/%d (%.1f%%)\n', ...
                    layer, cached_layer_tiles, length(layer_tiles), cache_rate);
        end
    end

    % 缓存命中率估计（基于流行度）
    if cached_tiles_count > 0
        cached_tile_ids = find(any(cache_state, 1));
        avg_popularity = mean([tiles(cached_tile_ids).popularity]);
        fprintf('  缓存瓦片平均流行度：%.4f\n', avg_popularity);
    end
end

%% 辅助函数：查找连接的 RSU（复用概率计算模块中的函数）
