function is_feasible = validate_final_solution(B_final, tiles, RSUs, dependency_matrix)
    % 验证最终缓存集合是否满足所有约束

    is_feasible = true;

    % 1. 检查 RSU 容量约束
    for r = 1:length(RSUs)
        RSU_tiles = B_final([tiles(B_final).RSU_id] == r);
        total_size = sum([tiles(RSU_tiles).size]);

        if total_size > RSUs(r).capacity
            fprintf('      验证失败：RSU %d 容量超限（%d > %d）\n', ...
                    r, total_size, RSUs(r).capacity);
            is_feasible = false;
        end
    end

    % 2. 检查层级依赖约束
    for i = 1:length(B_final)
        tile_id = B_final(i);
        dependencies = find(dependency_matrix(tile_id, :));

        for dep_id = dependencies
            if ~ismember(dep_id, B_final)
                fprintf('      验证失败：瓦片 %d (L%d) 依赖瓦片 %d (L%d) 未缓存\n', ...
                        tile_id, tiles(tile_id).layer, dep_id, tiles(dep_id).layer);
                is_feasible = false;
            end
        end
    end

    % 3. 检查闭合性（依赖传递）
    if is_feasible
        % 验证是否为闭合子图
        is_closed = verify_closure(B_final, dependency_matrix);
        if ~is_closed
            fprintf('      验证失败：缓存集合不是闭合子图\n');
            is_feasible = false;
        end
    end

    return;
end

%% 显示最终统计
