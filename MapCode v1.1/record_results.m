function results = record_results(results, t, hit_rate, avg_delay, total_utility, B_final, cache_state)
    % 记录每个时间片的结果

    % HLR-Cache结果
    results.hit_rate(t) = hit_rate;
    results.total_utility(t) = total_utility;
    results.avg_delay(t) = avg_delay;

    % 缓存利用率
    if ~isempty(cache_state)
        cache_utilization = sum(cache_state(:)) / numel(cache_state);
        results.cache_utilization(t) = cache_utilization;
    end


    % 缓存决策记录
    results.cache_decisions{t} = B_final;
    results.selected_tiles_count(t) = length(B_final);
end

%% 4.1 计算最终性能指标
