function is_feasible = validate_cache_set(cache_set, tiles, RSUs, dependency_matrix)
    % 验证缓存集合是否满足约束条件
    % 1. RSU 容量约束
    % 2. 层级依赖约束

    is_feasible = true;

    % 检查 RSU 容量约束
    for r = 1:length(RSUs)
        % 找出该 RSU 缓存的瓦片
        RSU_tiles = cache_set([tiles(cache_set).RSU_id] == r);

        % 计算总大小
        total_size = sum([tiles(RSU_tiles).size]);

        % 检查是否超容量
        if total_size > RSUs(r).capacity
            fprintf('      RSU %d 容量超限：%d > %d\n', r, total_size, RSUs(r).capacity);
            is_feasible = false;
        end
    end

    % 检查层级依赖约束
    for i = 1:length(cache_set)
        tile_id = cache_set(i);
        tile = tiles(tile_id);

        % 获取该瓦片的所有依赖
        dependencies = find(dependency_matrix(tile_id, :));

        % 检查每个依赖是否都在缓存集合中
        for dep_id = dependencies
            if ~ismember(dep_id, cache_set)
                fprintf('      依赖违规：瓦片 %d (L%d) 依赖瓦片 %d (L%d) 未缓存\n', ...
                        tile_id, tile.layer, dep_id, tiles(dep_id).layer);
                is_feasible = false;
            end
        end
    end

    if is_feasible
        fprintf('      缓存集合验证通过\n');
    else
        fprintf('      缓存集合验证失败\n');
    end
end

%% 辅助函数：计算缓存命中率
