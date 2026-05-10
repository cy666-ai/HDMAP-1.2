%% 系统模型初始化函数
% 包含所有初始化功能模块的实现

%% 2.1 初始化 RSU 集合
function RSUs = initialize_RSUs(params)
    % 生成 RSU 集合（模拟罗马地图分布）
    fprintf('  初始化 RSU 集合...\n');

    RSUs = struct();

    % 为每个 RSU 生成属性
    for i = 1:params.RSU_count
        RSUs(i).id = i;

        % 在罗马地图范围内生成坐标（模拟分布）
        % 使用简单的网格分布，实际可替换为真实罗马地图坐标
        grid_size = ceil(sqrt(params.RSU_count));
        row = ceil(i / grid_size);
        col = mod(i-1, grid_size) + 1;

        % 生成坐标（经度、纬度模拟值）
        RSUs(i).longitude = 12.4 + (col-1)*0.02; % 罗马经度范围约 12.4-12.6
        RSUs(i).latitude = 41.8 + (row-1)*0.015; % 罗马纬度范围约 41.8-42.0

        % RSU 属性
        RSUs(i).radius = params.RSU_radius;      % 通信半径
        RSUs(i).capacity = params.RSU_cache_capacity; % 缓存容量
        RSUs(i).used_capacity = 0;               % 已用容量
        RSUs(i).throughput = 100 + randi(50);    % 吞吐量（Mbps）
        RSUs(i).coverage_blocks = [];            % 覆盖的区块，稍后分配

        % 缓存状态初始化（空）
        RSUs(i).cached_tiles = [];
    end

    fprintf('    生成 %d 个 RSU\n', length(RSUs));
end

%% 2.2 初始化车辆集合
function vehicles = initialize_vehicles(params)
    % 生成车辆集合
    fprintf('  初始化车辆集合...\n');

    vehicles = struct();

    % 为每辆车生成属性
    for i = 1:params.vehicle_count
        vehicles(i).id = i;

        % 初始位置（随机分布在罗马地图内）
        vehicles(i).longitude = 12.4 + rand() * 0.2; % 12.4-12.6
        vehicles(i).latitude = 41.8 + rand() * 0.2;  % 41.8-42.0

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
function tiles = initialize_tiles(params)
    % 生成高精地图瓦片库
    fprintf('  初始化高精地图瓦片库...\n');

    tiles = struct();
    tile_id = 1;

    % 四层高精地图结构
    % L1: 原始感知层，瓦片数量最多
    % L2: 几何要素层，数量中等
    % L3: 语义拓扑层，数量较少
    % L4: 动态补充层，数量最少

    % 各层级瓦片数量比例
    layer_ratios = [0.4, 0.3, 0.2, 0.1]; % L1:L2:L3:L4

    % 总瓦片数量（根据区块数和每区块瓦片数计算）
    total_tiles = params.map_block_count * params.tile_per_block;

    % 按层级分配瓦片数量
    layer_tile_counts = round(total_tiles * layer_ratios);

    % 确保总和等于总瓦片数
    layer_tile_counts(end) = total_tiles - sum(layer_tile_counts(1:end-1));

    % 生成瓦片
    for layer = 1:params.layer_count
        for j = 1:layer_tile_counts(layer)
            tiles(tile_id).id = tile_id;
            tiles(tile_id).layer = layer;
            tiles(tile_id).layer_name = params.layer_names{layer};

            % 瓦片大小（按层级差异化）
            tiles(tile_id).size = params.tile_size(layer);

            % 所属区块（随机分配）
            tiles(tile_id).block_id = randi(params.map_block_count);

            % 所属 RSU（根据区块分配，稍后实现映射）
            tiles(tile_id).RSU_id = 0; % 稍后分配

            % 瓦片属性
            tiles(tile_id).popularity = rand(); % 流行度（0-1）
            tiles(tile_id).update_frequency = 0.1 + rand() * 0.9; % 更新频率

            % 依赖的瓦片（稍后根据依赖矩阵填充）
            tiles(tile_id).dependencies = [];

            tile_id = tile_id + 1;
        end
    end

    % 为瓦片分配 RSU（根据区块映射）
    % 假设每个区块属于一个 RSU 的覆盖范围
    blocks_per_RSU = ceil(params.map_block_count / params.RSU_count);

    for i = 1:length(tiles)
        block_id = tiles(i).block_id;
        RSU_id = ceil(block_id / blocks_per_RSU);
        RSU_id = min(RSU_id, params.RSU_count); % 确保不超过 RSU 数量
        tiles(i).RSU_id = RSU_id;
    end

    fprintf('    生成 %d 个瓦片（层级分布：', length(tiles));
    for layer = 1:params.layer_count
        count = sum([tiles.layer] == layer);
        fprintf('L%d:%d ', layer, count);
    end
    fprintf(')\n');
end

%% 2.4 构建依赖矩阵
function dependency_matrix = build_dependency_matrix(params, tiles)
    % 构建瓦片间的层级依赖关系矩阵
    fprintf('  构建层级依赖矩阵...\n');

    num_tiles = length(tiles);
    dependency_matrix = zeros(num_tiles, num_tiles);

    % 构建层级依赖关系（上层依赖下层）
    % L4 -> L3 -> L2 -> L1

    for i = 1:num_tiles
        tile_i = tiles(i);

        % 根据层级确定依赖关系
        switch tile_i.layer
            case 1 % L1: 原始感知层，没有依赖
                % 不依赖任何层

            case 2 % L2: 几何要素层，依赖 L1
                % 找到同区块的 L1 瓦片
                L1_tiles = find([tiles.layer] == 1 & [tiles.block_id] == tile_i.block_id);
                for j = L1_tiles
                    dependency_matrix(i, j) = 1;
                    tiles(i).dependencies = [tiles(i).dependencies, j];
                end

            case 3 % L3: 语义拓扑层，依赖 L2
                % 找到同区块的 L2 瓦片
                L2_tiles = find([tiles.layer] == 2 & [tiles.block_id] == tile_i.block_id);
                for j = L2_tiles
                    dependency_matrix(i, j) = 1;
                    tiles(i).dependencies = [tiles(i).dependencies, j];
                end

            case 4 % L4: 动态补充层，依赖 L3
                % 找到同区块的 L3 瓦片
                L3_tiles = find([tiles.layer] == 3 & [tiles.block_id] == tile_i.block_id);
                for j = L3_tiles
                    dependency_matrix(i, j) = 1;
                    tiles(i).dependencies = [tiles(i).dependencies, j];
                end
        end
    end

    % 验证依赖矩阵的传递性
    % 如果 A 依赖 B，B 依赖 C，则 A 也应依赖 C（隐式依赖）
    % 这里我们只记录直接依赖，隐式依赖在算法中处理

    fprintf('    依赖矩阵大小：%d×%d，非零元素：%d\n', ...
            size(dependency_matrix,1), size(dependency_matrix,2), nnz(dependency_matrix));
end

%% 2.5 初始化缓存状态
function cache_state = initialize_cache_state(params, RSUs, tiles)
    % 初始化缓存状态矩阵
    fprintf('  初始化缓存状态...\n');

    num_RSUs = length(RSUs);
    num_tiles = length(tiles);

    % 缓存状态矩阵：RSU × 瓦片，1 表示缓存，0 表示未缓存
    cache_state = zeros(num_RSUs, num_tiles);

    % 初始化每个 RSU 的缓存状态（空）
    for i = 1:num_RSUs
        RSUs(i).cached_tiles = [];
        RSUs(i).used_capacity = 0;
    end

    fprintf('    缓存状态矩阵：%d×%d\n', size(cache_state,1), size(cache_state,2));
end

%% 2.6 初始化交通流仿真引擎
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
function results = initialize_results(params)
    % 初始化结果记录结构体
    fprintf('  初始化结果记录...\n');

    results = struct();

    % 时间片结果记录
    results.time_slots = 1:params.time_slot_total;

    % HLR-Cache结果
    results.hit_rate = zeros(1, params.time_slot_total);      % 命中率
    results.total_utility = zeros(1, params.time_slot_total); % 总效用
    results.avg_delay = zeros(1, params.time_slot_total);     % 平均延迟
    results.cache_utilization = zeros(1, params.time_slot_total); % 缓存利用率

    % 对比算法结果
    results.comparison_hit_rate = struct();
    results.comparison_hit_rate.LRU = zeros(1, params.time_slot_total);
    results.comparison_hit_rate.FIFO = zeros(1, params.time_slot_total);
    results.comparison_hit_rate.Random = zeros(1, params.time_slot_total);
    results.comparison_hit_rate.MAMAB = zeros(1, params.time_slot_total);

    results.comparison_utility = struct();
    results.comparison_utility.LRU = zeros(1, params.time_slot_total);
    results.comparison_utility.FIFO = zeros(1, params.time_slot_total);
    results.comparison_utility.Random = zeros(1, params.time_slot_total);
    results.comparison_utility.MAMAB = zeros(1, params.time_slot_total);

    % 缓存决策记录
    results.cache_decisions = cell(1, params.time_slot_total);
    results.selected_tiles_count = zeros(1, params.time_slot_total);

    % 算法运行时间记录
    results.algorithm_time = struct();
    results.algorithm_time.prob_calculation = zeros(1, params.time_slot_total);
    results.algorithm_time.MWC = zeros(1, params.time_slot_total);
    results.algorithm_time.capacity_constraint = zeros(1, params.time_slot_total);

    % 最终统计
    results.final_stats = struct();

    fprintf('    结果记录初始化完成\n');
end

%% 辅助函数：显示初始化摘要
function display_initialization_summary(params, RSUs, vehicles, tiles, dependency_matrix)
    % 显示初始化摘要信息
    fprintf('\n系统初始化摘要：\n');
    fprintf('  RSU数量：%d\n', length(RSUs));
    fprintf('  车辆数量：%d\n', length(vehicles));
    fprintf('  瓦片数量：%d\n', length(tiles));

    % 瓦片层级分布
    layer_counts = zeros(1, params.layer_count);
    for i = 1:length(tiles)
        layer_counts(tiles(i).layer) = layer_counts(tiles(i).layer) + 1;
    end

    fprintf('  瓦片层级分布：');
    for layer = 1:params.layer_count
        fprintf(' L%d:%d', layer, layer_counts(layer));
    end
    fprintf('\n');

    % 依赖关系统计
    num_dependencies = nnz(dependency_matrix);
    fprintf('  依赖关系数量：%d（平均每瓦片：%.2f）\n', ...
            num_dependencies, num_dependencies/length(tiles));

    % RSU 覆盖统计
    tiles_per_RSU = zeros(1, length(RSUs));
    for i = 1:length(tiles)
        RSU_id = tiles(i).RSU_id;
        if RSU_id > 0 && RSU_id <= length(RSUs)
            tiles_per_RSU(RSU_id) = tiles_per_RSU(RSU_id) + 1;
        end
    end

    fprintf('  RSU 瓦片覆盖：平均 %.1f，最小 %d，最大 %d\n', ...
            mean(tiles_per_RSU), min(tiles_per_RSU), max(tiles_per_RSU));
end