function violations = find_dependency_violations(B_final, tiles, dependency_matrix)
    % 查找层级依赖违规
    % 违规：选中上层瓦片但未选中其依赖的下层瓦片

    violations = [];

    for i = 1:length(B_final)
        tile_id = B_final(i);
        tile = tiles(tile_id);

        % 获取该瓦片的所有依赖
        dependencies = find(dependency_matrix(tile_id, :));

        for dep_id = dependencies
            if ~ismember(dep_id, B_final)
                % 发现违规
                violation = struct();
                violation.upper_tile = tile_id;
                violation.upper_layer = tile.layer;
                violation.missing_dependency = dep_id;
                violation.missing_layer = tiles(dep_id).layer;
                violations = [violations, violation];
            end
        end
    end
end

%% 修正依赖违规
