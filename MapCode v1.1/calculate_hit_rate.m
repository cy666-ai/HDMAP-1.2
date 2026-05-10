function hit_rate = calculate_hit_rate(requests, cache_set, tiles)
    % 计算给定请求序列和缓存集合的命中率

    if isempty(requests)
        hit_rate = 0;
        return;
    end

    hit_count = 0;
    total_requests = length(requests);

    for i = 1:total_requests
        if ismember(requests(i), cache_set)
            hit_count = hit_count + 1;
        end
    end

    hit_rate = hit_count / total_requests;
end

%% 辅助函数：计算平均传输延迟
