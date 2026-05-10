function requests = generate_requests(params, vehicles, tiles, t)
    % 生成车辆对瓦片的请求序列

    fprintf('    生成车辆请求序列...\n');

    num_vehicles = length(vehicles);
    requests = [];

    % 每辆车生成一个请求
    for v = 1:num_vehicles
        vehicle = vehicles(v);

        % 确定车辆当前连接的 RSU
        RSU_id = find_connected_RSU(vehicle, params.RSUs);

        if RSU_id > 0
            % 从该 RSU 覆盖的瓦片中随机选择一个
            RSU_tiles = find([tiles.RSU_id] == RSU_id);

            if ~isempty(RSU_tiles)
                % 基于流行度加权随机选择
                popularities = [tiles(RSU_tiles).popularity];
                probabilities = popularities / sum(popularities);

                % 使用轮盘赌选择
                cum_prob = cumsum(probabilities);
                rand_val = rand();
                selected_idx = find(cum_prob >= rand_val, 1);

                if ~isempty(selected_idx)
                    tile_id = RSU_tiles(selected_idx);
                    requests = [requests, tile_id];

                    % 记录到车辆历史
                    vehicles(v).request_history = [vehicles(v).request_history, tile_id];
                end
            end
        end
    end

    fprintf('      生成 %d 个请求\n', length(requests));

    % 保存更新后的车辆数据
    params.vehicles = vehicles;
end

%% 3.1 更新交通流
