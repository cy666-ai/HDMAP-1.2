function bandwidth_utilization = calculate_bandwidth_utilization(requests, cache_set, tiles, params)
    % 计算带宽利用率
    % 基于实际传输数据量和带宽容量

    if isempty(requests)
        bandwidth_utilization = 0;
        return;
    end

    total_data = 0;
    total_requests = length(requests);

    for i = 1:total_requests
        tile_size = tiles(requests(i)).size;

        if ~ismember(requests(i), cache_set)
            % 未命中：需要从云端下载，占用带宽
            total_data = total_data + tile_size;
        end
        % 命中：本地传输，不占用骨干网带宽（简化）
    end

    % 带宽利用率 = 总数据量 / (带宽 × 时间)
    % 简化：假设每个请求在一个时间单位内
    bandwidth_utilization = total_data / (params.bandwidth * total_requests);
end

%% 辅助函数：生成权值数组（正收益/负成本）
