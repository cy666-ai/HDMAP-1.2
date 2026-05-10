%% 速度感知概率分布计算函数
% 基于论文第2章定理1与推论1实现

%% 3.3 速度感知概率分布计算
function download_prob = calculate_download_probability(params, vehicles, RSUs, tiles, t)
    % 计算车辆在各 RSU 下载对应瓦片的概率
    % 基于定理1：考虑车辆速度、停留时间、吞吐量、请求序列

    fprintf('    计算速度感知下载概率...\n');

    num_vehicles = length(vehicles);
    num_RSUs = length(RSUs);
    num_tiles = length(tiles);

    % 初始化概率矩阵：车辆 × RSU × 瓦片
    % 简化：计算每个 RSU-瓦片对的平均概率
    prob_matrix = zeros(num_RSUs, num_tiles);

    % 计算每个车辆在当前时间片的连接概率
    for v = 1:num_vehicles
        vehicle = vehicles(v);

        % 车辆当前连接的 RSU（根据位置判断）
        current_RSU = find_connected_RSU(vehicle, RSUs);

        if current_RSU > 0
            % 计算在当前 RSU 的停留时间估计
            stay_time = estimate_stay_time(vehicle, RSUs(current_RSU));

            % 计算车辆速度对下载概率的影响
            speed_factor = calculate_speed_factor(vehicle.speed);

            % 计算 RSU 吞吐量影响
            throughput_factor = RSUs(current_RSU).throughput / 100; % 归一化

            % 计算基础连接概率
            base_prob = min(1, stay_time * speed_factor * throughput_factor / 10);

            % 为该 RSU 覆盖的所有瓦片分配基础概率
            RSU_tiles = find([tiles.RSU_id] == current_RSU);
            for tile_idx = RSU_tiles
                % 考虑瓦片流行度
                tile_popularity = tiles(tile_idx).popularity;

                % 考虑瓦片层级（高层级瓦片可能更小，下载概率更高）
                layer_factor = 1.0 / tiles(tile_idx).layer; % 高层级因子小

                % 最终概率
                prob = base_prob * tile_popularity * layer_factor;

                % 平滑处理
                prob = prob * (1 - params.prob_smoothing) + params.prob_smoothing * rand() * 0.1;

                % 累积到概率矩阵（多个车辆的概率取平均）
                prob_matrix(current_RSU, tile_idx) = prob_matrix(current_RSU, tile_idx) + prob;
            end
        end
    end

    % 平均化概率
    for r = 1:num_RSUs
        RSU_tiles = find([tiles.RSU_id] == r);
        if ~isempty(RSU_tiles)
            % 计算该 RSU 的平均车辆数
            vehicle_count = sum(arrayfun(@(v) find_connected_RSU(vehicles(v), RSUs) == r, 1:num_vehicles));
            if vehicle_count > 0
                prob_matrix(r, RSU_tiles) = prob_matrix(r, RSU_tiles) / vehicle_count;
            end
        end
    end

    % 确保概率在 [0, 1] 范围内
    prob_matrix = max(0, min(1, prob_matrix));

    % 输出为三维数组：时间片 × RSU × 瓦片（简化：当前时间片）
    download_prob = zeros(1, num_RSUs, num_tiles);
    download_prob(1, :, :) = prob_matrix;

    % 显示统计信息
    avg_prob = mean(prob_matrix(prob_matrix > 0));
    fprintf('      平均下载概率：%.4f，非零元素：%d/%d\n', ...
            avg_prob, nnz(prob_matrix), numel(prob_matrix));
end

%% 定理1实现：全概率公式计算
function prob = theorem1_calculation(vehicle, RSU, tile, params)
    % 定理1：基于全概率公式的下载概率计算
    % P(download|v,s,t) = Σ_{r∈R} P(r|v,s) * P(download|r,t)

    % 简化实现：计算车辆在 RSU r 的连接概率 P(r|v,s)
    P_connection = calculate_connection_probability(vehicle, RSU);

    % 计算在连接条件下下载瓦片 t 的概率 P(download|r,t)
    P_download_given_connection = calculate_download_given_connection(RSU, tile);

    % 全概率公式
    prob = P_connection * P_download_given_connection;

    % 贝叶斯修正（考虑历史请求）
    prob = bayesian_update(prob, vehicle, tile);
end

%% 推论1实现：卷积简化计算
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
function RSU_id = find_connected_RSU(vehicle, RSUs)
    % 根据车辆位置查找连接的 RSU
    % 简化：查找距离最近的 RSU 是否在通信范围内

    min_distance = inf;
    RSU_id = 0;

    for i = 1:length(RSUs)
        % 计算距离（简化：欧氏距离）
        distance = sqrt((vehicle.longitude - RSUs(i).longitude)^2 + ...
                        (vehicle.latitude - RSUs(i).latitude)^2);

        % 转换为近似米（1度 ≈ 111km）
        distance_m = distance * 111000;

        if distance_m < RSUs(i).radius && distance_m < min_distance
            min_distance = distance_m;
            RSU_id = i;
        end
    end
end

%% 辅助函数：估计停留时间
function stay_time = estimate_stay_time(vehicle, RSU)
    % 估计车辆在 RSU 覆盖范围内的停留时间
    % 基于速度、方向和 RSU 半径

    % 简化模型：停留时间 = 2 * RSU半径 / 车辆速度
    % 假设车辆穿过 RSU 覆盖区域

    speed_mps = vehicle.speed * 1000 / 3600; % km/h -> m/s

    if speed_mps > 0
        stay_time = (2 * RSU.radius) / speed_mps; % 秒
    else
        stay_time = 30; % 默认值
    end

    % 添加随机变化
    stay_time = stay_time * (0.8 + 0.4 * rand());
end

%% 辅助函数：计算速度因子
function factor = calculate_speed_factor(speed)
    % 计算速度对下载概率的影响因子
    % 高速移动时下载概率降低

    % Sigmoid 函数：速度越高，因子越小
    factor = 1 / (1 + exp(0.1 * (speed - 60))); % 60 km/h 为转折点
end

%% 辅助函数：计算连接概率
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
function prob = calculate_download_given_connection(RSU, tile)
    % 在已连接条件下下载特定瓦片的概率
    % 基于瓦片属性、RSU 状态等

    % 基础概率
    base_prob = 0.5;

    % 瓦片流行度影响
    popularity_factor = tile.popularity;

    % 瓦片层级影响（高层级可能更重要）
    layer_factor = 1.0 / tile.layer;

    % 瓦片大小影响（大文件下载概率低）
    size_factor = 1 / sqrt(tile.size);

    % RSU 负载影响
    load_factor = 1 - (RSU.used_capacity / RSU.capacity) * 0.5;

    % 综合概率
    prob = base_prob * popularity_factor * layer_factor * size_factor * load_factor;
end

%% 辅助函数：贝叶斯更新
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
function display_probability_stats(prob_matrix, RSUs, tiles)
    % 显示概率矩阵的统计信息

    num_RSUs = size(prob_matrix, 1);
    num_tiles = size(prob_matrix, 2);

    fprintf('\n下载概率统计：\n');

    % 整体统计
    non_zero = prob_matrix(prob_matrix > 0);
    if ~isempty(non_zero)
        fprintf('  非零概率：%d/%d (%.1f%%)\n', ...
                length(non_zero), numel(prob_matrix), ...
                length(non_zero)/numel(prob_matrix)*100);
        fprintf('  概率范围：[%.4f, %.4f]\n', min(non_zero), max(non_zero));
        fprintf('  平均值：%.4f，中位数：%.4f\n', mean(non_zero), median(non_zero));
    end

    % 按 RSU 统计
    fprintf('  按 RSU 统计：\n');
    for r = 1:min(5, num_RSUs) % 显示前5个 RSU
        RSU_probs = prob_matrix(r, :);
        RSU_non_zero = RSU_probs(RSU_probs > 0);
        if ~isempty(RSU_non_zero)
            fprintf('    RSU %d: 非零 %d，平均 %.4f\n', ...
                    r, length(RSU_non_zero), mean(RSU_non_zero));
        end
    end

    % 按层级统计
    fprintf('  按瓦片层级统计：\n');
    for layer = 1:4
        layer_tiles = find([tiles.layer] == layer);
        if ~isempty(layer_tiles)
            layer_probs = prob_matrix(:, layer_tiles);
            layer_non_zero = layer_probs(layer_probs > 0);
            if ~isempty(layer_non_zero)
                fprintf('    L%d: 瓦片 %d，平均概率 %.4f\n', ...
                        layer, length(layer_tiles), mean(layer_non_zero));
            end
        end
    end
end