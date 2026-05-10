function vehicles = initialize_vehicles(params)
    % 生成车辆集合
    fprintf('  初始化车辆集合...\n');

    vehicles = struct();

    % 为每辆车生成属性
    for i = 1:params.vehicle_count
        vehicles(i).id = i;

        % 初始位置（随机分布在 HM_Map.m 的 RSU 坐标范围内）
        % RSU 坐标范围：纬度 41.890234-41.894323，经度 12.498359-12.506270
        lat_min = 41.890234;
        lat_max = 41.894323;
        lon_min = 12.498359;
        lon_max = 12.506270;

        vehicles(i).latitude = lat_min + rand() * (lat_max - lat_min);
        vehicles(i).longitude = lon_min + rand() * (lon_max - lon_min);

        % 初始速度（正态分布）
        vehicles(i).speed = max(20, params.vehicle_speed_mean + randn() * params.vehicle_speed_std);

        % 初始方向（角度，0-360度）
        vehicles(i).direction = rand() * 360;

        % 车辆状态
        vehicles(i).current_RSU = 0;      % 当前连接的 RSU，0 表示无连接
        vehicles(i).remaining_time_in_RSU = 0; % 在当前 RSU 的剩余时间

        % 行驶历史
        vehicles(i).trajectory = [];      % 历史位置
        vehicles(i).request_history = []; % 请求历史

        % 转向意图
        vehicles(i).turn_intent = randsample([-1, 0, 1], 1, true, params.turn_prob); % -1:左转, 0:直行, 1:右转
    end

    fprintf('    生成 %d 辆车\n', length(vehicles));
end

%% 2.3 初始化瓦片库
