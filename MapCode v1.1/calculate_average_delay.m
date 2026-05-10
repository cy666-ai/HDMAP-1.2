function avg_delay = calculate_average_delay(requests, cache_set, tiles, params)
    % 计算平均传输延迟
    % 命中：本地延迟（低）
    % 未命中：云端延迟（高）

    if isempty(requests)
        avg_delay = 0;
        return;
    end

    total_delay = 0;
    total_requests = length(requests);

    for i = 1:total_requests
        if ismember(requests(i), cache_set)
            % 命中：本地延迟（与瓦片大小成正比）
            tile_size = tiles(requests(i)).size;
            delay = tile_size * 0.1; % 简化模型
        else
            % 未命中：云端延迟（更高）
            tile_size = tiles(requests(i)).size;
            delay = tile_size * 1.0; % 云端延迟更高
        end

        total_delay = total_delay + delay;
    end

    avg_delay = total_delay / total_requests;
end

%% 辅助函数：计算带宽利用率
