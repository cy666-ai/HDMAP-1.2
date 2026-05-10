function B_final = fix_dependency_violations(params, B_final, violations, ...
                                             net_profit, tiles, dependency_matrix)
    % 修正依赖违规
    % 策略：添加缺失的依赖瓦片，或移除违规的上层瓦片

    for v = 1:length(violations)
        violation = violations(v);

        upper_tile = violation.upper_tile;
        missing_dep = violation.missing_dependency;

        % 决策：添加依赖 vs 移除上层
        % 基于收益比较和依赖传递性

        % 计算添加依赖的收益
        dep_profit = net_profit(missing_dep);

        % 检查缺失依赖是否还有自己的依赖
        dep_dependencies = find(dependency_matrix(missing_dep, :));
        missing_dep_deps = setdiff(dep_dependencies, B_final);

        if dep_profit >= 0 || isempty(missing_dep_deps)
            % 情况1：依赖瓦片有正收益，或没有额外依赖 -> 添加依赖
            B_final = union(B_final, missing_dep);
            fprintf('          添加缺失依赖：瓦片 %d (L%d)\n', ...
                    missing_dep, tiles(missing_dep).layer);

            % 递归处理新添加瓦片的依赖
            if ~isempty(missing_dep_deps)
                for dep_dep = missing_dep_deps
                    if ~ismember(dep_dep, B_final)
                        B_final = union(B_final, dep_dep);
                        fprintf('          添加传递依赖：瓦片 %d (L%d)\n', ...
                                dep_dep, tiles(dep_dep).layer);
                    end
                end
            end
        else
            % 情况2：依赖瓦片有负收益且有额外依赖 -> 移除上层瓦片
            B_final = setdiff(B_final, upper_tile);
            fprintf('          移除违规上层：瓦片 %d (L%d)\n', ...
                    upper_tile, tiles(upper_tile).layer);
        end
    end
end

%% 重新检查容量约束
