function prob = calculate_connection_probability(vehicle, RSU)
    % 计算车辆与 RSU 的连接概率
    % 基于距离、信号强度等

    % 计算距离
    distance = sqrt((vehicle.longitude - RSU.longitude)^2 + ...
                    (vehicle.latitude - RSU.latitude)^2) * 111000; % 米

    % 距离概率（RSU 半径内概率较高）
    if distance <= RSU.radius
        prob = 1 - (distance / RSU.radius)^2; % 距离越近概率越高
    else
        prob = 0;
    end

    % 考虑速度影响
    speed_factor = calculate_speed_factor(vehicle.speed);
    prob = prob * speed_factor;
end

%% 辅助函数：计算连接条件下的下载概率
