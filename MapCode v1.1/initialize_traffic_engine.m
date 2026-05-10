function traffic_engine = initialize_traffic_engine(params)
    % 初始化交通流仿真引擎
    fprintf('  初始化交通流仿真引擎...\n');

    traffic_engine = struct();

    % 路网拓扑（简化版）
    traffic_engine.road_network = struct();
    traffic_engine.road_network.nodes = []; % 路口节点
    traffic_engine.road_network.edges = []; % 道路边

    % 交通流参数
    traffic_engine.time_step = 1; % 时间步长（秒）
    traffic_engine.simulation_time = params.time_slot_total; % 总仿真时间

    % 统计信息
    traffic_engine.stats = struct();
    traffic_engine.stats.vehicle_count = params.vehicle_count;
    traffic_engine.stats.total_requests = 0;
    traffic_engine.stats.average_speed = params.vehicle_speed_mean;

    % 初始化罗马地图简化路网（网格状）
    grid_size = 10;
    traffic_engine.road_network.grid_size = grid_size;

    fprintf('    交通流引擎初始化完成\n');
end

%% 2.7 初始化结果记录
