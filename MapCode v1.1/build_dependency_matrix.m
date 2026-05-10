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
