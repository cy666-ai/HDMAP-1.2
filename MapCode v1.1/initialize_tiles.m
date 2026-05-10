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
