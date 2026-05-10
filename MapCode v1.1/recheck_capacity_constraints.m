function B_final = recheck_capacity_constraints(params, B_final, net_profit, tiles, RSUs)
    % 在修正依赖后重新检查容量约束

    num_RSUs = length(RSUs);

    for r = 1:num_RSUs
        RSU_tiles = B_final([tiles(B_final).RSU_id] == r);

        if isempty(RSU_tiles)
            continue;
        end

        total_size = sum([tiles(RSU_tiles).size]);

        if total_size > RSUs(r).capacity
            % 再次削减
            B_final = prune_RSU_tiles(params, B_final, RSU_tiles, r, ...
                                      net_profit, tiles, RSUs);
        end
    end
end

%% 验证最终解决方案
