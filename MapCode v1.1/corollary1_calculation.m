function prob = corollary1_calculation(vehicle, RSU, tile, params)
    % 推论1：通过卷积简化概率计算
    % 适用于高速移动场景

    % 获取车辆速度
    v = vehicle.speed;

    % 速度概率密度函数（假设正态分布）
    speed_pdf = normpdf(v, params.vehicle_speed_mean, params.vehicle_speed_std);

    % RSU 停留时间分布（假设指数分布）
    stay_time_mean = estimate_stay_time(vehicle, RSU);
    stay_time_pdf = exppdf(stay_time_mean, 5); % 简化

    % 卷积计算
    % 简化实现：使用速度因子和停留时间因子乘积
    speed_factor = 1 / (1 + exp(-0.1*(v - 50))); % Sigmoid 函数
    time_factor = min(1, stay_time_mean / 30);   % 归一化

    % 基础概率
    base_prob = speed_factor * time_factor;

    % 瓦片特定因子
    tile_factor = tile.popularity * (1.0 / tile.layer);

    % 最终概率
    prob = base_prob * tile_factor;

    % 限制在 [0,1] 范围
    prob = max(0, min(1, prob));
end

%% 辅助函数：查找车辆连接的 RSU
