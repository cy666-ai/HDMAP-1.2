function B_final = fix_dependencies_simple(B_final, tiles, dependency_matrix)
    % 简化依赖修正

    % 检查每个选中的瓦片
    i = 1;
    while i <= length(B_final)
        tile_id = B_final(i);

        % 获取该瓦片的所有依赖
        dependencies = find(dependency_matrix(tile_id, :));

        % 检查每个依赖是否都在缓存集合中
        all_deps_cached = true;
        for dep_id = dependencies
            if ~ismember(dep_id, B_final)
                all_deps_cached = false;
                break;
            end
        end

        % 如果依赖不满足，移除该瓦片
        if ~all_deps_cached
            B_final(i) = [];
        else
            i = i + 1;
        end
    end
end

%% 简化算法评估
