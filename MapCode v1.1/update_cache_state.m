function cache_state = update_cache_state(params, cache_state, B_final, tiles, RSUs)
    % 更新缓存状态矩阵

    fprintf('    更新缓存状态...\n');

    % 重置缓存状态
    cache_state(:) = 0;

    % 更新每个 RSU 的缓存状态
    for i = 1:length(RSUs)
        RSUs(i).cached_tiles = [];
        RSUs(i).used_capacity = 0;
    end

    % 设置新的缓存状态
    for i = 1:length(B_final)
        tile_id = B_final(i);
        tile = tiles(tile_id);
        RSU_id = tile.RSU_id;

        if RSU_id > 0 && RSU_id <= size(cache_state, 1)
            cache_state(RSU_id, tile_id) = 1;

            % 更新 RSU 缓存信息
            RSUs(RSU_id).cached_tiles = [RSUs(RSU_id).cached_tiles, tile_id];
            RSUs(RSU_id).used_capacity = RSUs(RSU_id).used_capacity + tile.size;
        end
    end

    % 显示缓存状态统计
    display_cache_stats(cache_state, RSUs, tiles);

    fprintf('      缓存状态更新完成\n');
end

%% 3.2 生成车辆请求序列
