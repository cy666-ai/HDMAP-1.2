function [hit_rate, avg_delay, total_utility] = process_requests(params, requests, cache_state, RSUs, tiles, t)
    % 处理车辆请求，统计命中率、延迟和效用

    fprintf('    处理车辆请求...\n');

    num_requests = length(requests);

    if num_requests == 0
        hit_rate = 0;
        avg_delay = 0;
        total_utility = 0;
        fprintf('      无请求\n');
        return;
    end

    % 初始化统计
    hit_count = 0;
    total_delay = 0;
    total_utility = 0;

    % 处理每个请求
    for i = 1:num_requests
        tile_id = requests(i);

        if tile_id < 1 || tile_id > length(tiles)
            continue; % 无效瓦片 ID
        end

        tile = tiles(tile_id);
        RSU_id = tile.RSU_id;

        % 检查是否命中
        if RSU_id > 0 && RSU_id <= size(cache_state, 1)
            if cache_state(RSU_id, tile_id) == 1
                % 命中
                hit_count = hit_count + 1;

                % 计算命中延迟（本地传输）
                delay = calculate_hit_delay(tile, RSUs(RSU_id), params);

                % 计算命中效用
                utility = calculate_hit_utility(tile, params);
            else
                % 未命中
                % 回源到云端
                delay = calculate_miss_delay(tile, params);

                % 未命中效用（负值，表示成本）
                utility = calculate_miss_utility(tile, params);
            end
        else
            % 无效 RSU，视为未命中
            delay = calculate_miss_delay(tile, params);
            utility = calculate_miss_utility(tile, params);
        end

        total_delay = total_delay + delay;
        total_utility = total_utility + utility;
    end

    % 计算平均指标
    avg_delay = total_delay / num_requests;
    hit_rate = hit_count / num_requests;

    fprintf('      请求数：%d，命中数：%d，命中率：%.2f%%\n', ...
            num_requests, hit_count, hit_rate*100);
    fprintf('      总延迟：%.2f，平均延迟：%.2f，总效用：%.2f\n', ...
            total_delay, avg_delay, total_utility);
end

%% 3.7 更新缓存状态
