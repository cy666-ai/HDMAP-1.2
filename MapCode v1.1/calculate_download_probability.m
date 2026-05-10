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
            base_prob = min(1, stay_time * speed_factor * throughput_factor / 2);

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
