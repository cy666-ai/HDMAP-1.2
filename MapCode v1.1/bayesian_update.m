function updated_prob = bayesian_update(prior_prob, vehicle, tile)
    % 贝叶斯更新：根据历史请求更新概率

    % 检查车辆历史请求
    if isfield(vehicle, 'request_history') && ~isempty(vehicle.request_history)
        % 统计该瓦片的历史请求次数
        history_requests = vehicle.request_history;
        tile_request_count = sum(history_requests == tile.id);

        % 贝叶斯更新公式：P(A|B) = P(B|A)*P(A) / P(B)
        % 简化：增加历史请求的权重
        if tile_request_count > 0
            likelihood = 0.7; % P(B|A)
            evidence = 0.3;   % P(B)
            posterior = (likelihood * prior_prob) / evidence;
            updated_prob = 0.7 * posterior + 0.3 * prior_prob; % 平滑
        else
            updated_prob = prior_prob * 0.9; % 无历史请求时稍降低
        end
    else
        updated_prob = prior_prob;
    end
end

%% 辅助函数：显示概率统计
