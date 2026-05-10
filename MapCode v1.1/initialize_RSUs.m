function RSUs = initialize_RSUs(params)
    % 生成 RSU 集合（使用 HM_Map.m 中的真实罗马地图分布）
    fprintf('  初始化 RSU 集合...\n');

    % HM_Map.m 中的 RSU 坐标数据（纬度, 经度）
    % 共 33 个 RSU，与 params.RSU_count 默认值一致
    P_RSU = [41.890843, 12.498359;
             41.89158578343158, 12.499088433064271;
             41.89200108780592, 12.49949612882326;
             41.89353830222886, 12.501073143825243;
             41.894063493475194, 12.501619366973616;
             41.89478633026997, 12.502332491650654;
             41.89061296453875, 12.499517925125907;
             41.89094616613163, 12.499806209565199;
             41.891623858924184, 12.500526920663429;
             41.89266297391715, 12.50155108906951;
             41.89301310670516, 12.50193041071574;
             41.89360606910373, 12.502484220296488;
             41.89431761671564, 12.503182172096881;
             41.890324941423444, 12.500989693057814;
             41.89109300018128, 12.501702817723436;
             41.8915673848072, 12.502203522284217;
             41.89239190207172, 12.503015270573806;
             41.89298487023722, 12.50358425301978;
             41.89373595536069, 12.504304964127888;
             41.89023458096101, 12.50294699269303;
             41.8905226044869, 12.50409254401735;
             41.890940518665765, 12.505351891833481;
             41.89123418645127, 12.506254677314423;
             41.89118900687983, 12.502393183114423;
             41.891527852886654, 12.50353114800637;
             41.891934465722194, 12.504782909387508;
             41.892262013068446, 12.505769145627195;
             41.893227703227005, 12.50670227683859;
             41.89208694486819, 12.50322769070185;
             41.89245402280084, 12.504426347054698;
             41.89321076142455, 12.505200163181224;
             41.893747249806594, 12.505776732071821;
             41.894323263877986, 12.506269850191664];

    % 确定实际使用的 RSU 数量
    num_RSU_coords = size(P_RSU, 1);
    if params.RSU_count > num_RSU_coords
        fprintf('  警告：请求的 RSU 数量 (%d) 大于可用坐标数 (%d)，使用 %d 个 RSU\n', ...
                params.RSU_count, num_RSU_coords, num_RSU_coords);
        actual_RSU_count = num_RSU_coords;
    else
        actual_RSU_count = params.RSU_count;
    end

    RSUs = struct();

    % 为每个 RSU 生成属性
    for i = 1:actual_RSU_count
        RSUs(i).id = i;

        % 使用 HM_Map.m 中的真实坐标
        RSUs(i).latitude = P_RSU(i, 1);
        RSUs(i).longitude = P_RSU(i, 2);

        % RSU 属性
        RSUs(i).radius = params.RSU_radius;      % 通信半径
        RSUs(i).capacity = params.RSU_cache_capacity; % 缓存容量
        RSUs(i).used_capacity = 0;               % 已用容量
        RSUs(i).throughput = 100 + randi(50);    % 吞吐量（Mbps）
        RSUs(i).coverage_blocks = [];            % 覆盖的区块，稍后分配

        % 缓存状态初始化（空）
        RSUs(i).cached_tiles = [];

        % 初始化邻居列表（连接的其他RSU）
        RSUs(i).neighbors = [];
    end

    % 更新 params.RSU_count 以反映实际数量
    params.RSU_count = actual_RSU_count;

    % 添加 RSU 连接关系（模拟道路网络）
    % 从 HM_Map.m 中获取连接对
    connect_pairs = [1,2;1,7;2,3;2,8;3,4;3,9;4,5;4,10;5,6;5,12;6,13;
        7,8;7,14;8,9;9,10;9,15;10,11;10,16;11,12;11,17;12,13;12,18;13,19;
        14,15;14,20;15,16;16,17;16,24;17,18;17,29;18,19;18,30;19,31;
        20,21;20,24;21,22;21,25;22,23;22,26;23,27;24,25;25,29;26,27;26,30;27,28;27,31;28,32;
        29,30;30,31;31,32;32,33];

    % 只保留实际使用的 RSU 之间的连接
    valid_pairs = [];
    for i = 1:size(connect_pairs, 1)
        if connect_pairs(i,1) <= actual_RSU_count && connect_pairs(i,2) <= actual_RSU_count
            valid_pairs = [valid_pairs; connect_pairs(i,:)];
        end
    end

    % 将连接信息存储在 params 中
    params.RSU_connections = valid_pairs;

    % 为每个 RSU 填充邻居列表
    for i = 1:size(valid_pairs, 1)
        rsu1 = valid_pairs(i,1);
        rsu2 = valid_pairs(i,2);
        RSUs(rsu1).neighbors = [RSUs(rsu1).neighbors, rsu2];
        RSUs(rsu2).neighbors = [RSUs(rsu2).neighbors, rsu1];
    end

    % 计算平面坐标（米）用于可视化
    % 简单近似：1度纬度 ≈ 111,000米，1度经度 ≈ 111,000 * cos(纬度)米
    lat_ref = P_RSU(1,1); % 第一个点的纬度作为参考
    lon_ref = P_RSU(1,2); % 第一个点的经度作为参考
    meters_per_degree_lat = 111000;
    meters_per_degree_lon = 111000 * cosd(lat_ref);

    for i = 1:actual_RSU_count
        % 计算相对于第一个点的平面坐标（米）
        RSUs(i).x_m = (P_RSU(i,2) - lon_ref) * meters_per_degree_lon;
        RSUs(i).y_m = (P_RSU(i,1) - lat_ref) * meters_per_degree_lat;
    end

    fprintf('    生成 %d 个 RSU（使用 HM_Map.m 真实坐标）\n', length(RSUs));
    fprintf('    RSU 连接数：%d（模拟道路网络）\n', size(valid_pairs, 1));
end

%% 2.2 初始化车辆集合
