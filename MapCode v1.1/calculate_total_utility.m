function total_utility = calculate_total_utility(cache_set, net_profit)
    % 计算缓存集合的总效用
    % 总效用 = Σ_{i∈缓存集合} W_net(i)

    if isempty(cache_set)
        total_utility = 0;
    else
        total_utility = sum(net_profit(cache_set));
    end
end

%% 辅助函数：验证缓存集合可行性
