function [vehicles, traffic_engine] = update_traffic(params, vehicles, traffic_engine, t)
    % 更新车辆位置、速度、转向

    % 简化：随机更新车辆状态
    for v = 1:length(vehicles)
        % 更新位置（随机移动）
        vehicles(v).longitude = vehicles(v).longitude + (rand() - 0.5) * 0.01;
        vehicles(v).latitude = vehicles(v).latitude + (rand() - 0.5) * 0.01;

        % 边界检查（罗马地图范围）
        vehicles(v).longitude = max(12.4, min(12.6, vehicles(v).longitude));
        vehicles(v).latitude = max(41.8, min(42.0, vehicles(v).latitude));

        % 更新速度（带随机波动）
        speed_change = randn() * 5; % 5 km/h 标准差
        vehicles(v).speed = max(20, min(120, vehicles(v).speed + speed_change));

        % 更新方向（随机变化）
        vehicles(v).direction = mod(vehicles(v).direction + (rand() - 0.5) * 30, 360);

        % 随机更新转向意图（每10个时间片更新一次）
        if mod(t, 10) == 0
            vehicles(v).turn_intent = randsample([-1, 0, 1], 1, true, params.turn_prob);
        end

        % 更新当前连接的 RSU
        vehicles(v).current_RSU = find_connected_RSU(vehicles(v), params.RSUs);

        % 更新在 RSU 的剩余时间
        if vehicles(v).current_RSU > 0
            vehicles(v).remaining_time_in_RSU = estimate_stay_time(vehicles(v), params.RSUs(vehicles(v).current_RSU));
        else
            vehicles(v).remaining_time_in_RSU = 0;
        end
    end

    % 更新交通流统计
    traffic_engine.stats.total_requests = traffic_engine.stats.total_requests + length(vehicles);
    traffic_engine.stats.average_speed = mean([vehicles.speed]);

    fprintf('      交通流更新：%d 辆车，平均速度 %.1f km/h\n', ...
            length(vehicles), traffic_engine.stats.average_speed);
end

%% 辅助函数：计算命中延迟
