function RSU_id = find_connected_RSU(vehicle, RSUs)
    % 根据车辆位置查找连接的 RSU

    min_distance = inf;
    RSU_id = 0;

    for i = 1:length(RSUs)
        distance = sqrt((vehicle.longitude - RSUs(i).longitude)^2 + ...
                        (vehicle.latitude - RSUs(i).latitude)^2) * 111000;

        if distance < RSUs(i).radius && distance < min_distance
            min_distance = distance;
            RSU_id = i;
        end
    end
end

%% 辅助函数：估计停留时间（复用概率计算模块中的函数）
