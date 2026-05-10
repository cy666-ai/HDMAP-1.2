function stay_time = estimate_stay_time(vehicle, RSU)
    % 估计车辆在 RSU 覆盖范围内的停留时间

    speed_mps = vehicle.speed * 1000 / 3600;

    if speed_mps > 0
        stay_time = (2 * RSU.radius) / speed_mps;
    else
        stay_time = 30;
    end

    stay_time = stay_time * (0.8 + 0.4 * rand());
end