%% RSU 容量约束修正算法
% 实现论文第3章算法2

%% 3.6 RSU 容量约束修正算法
function B_final = capacity_constraint_algorithm(params, B_MWC, net_profit, tiles, RSUs, dependency_matrix)
    % 实现 RSU 容量约束修正算法
    % 输入：B_MWC、W_net、瓦片大小、RSU 容量、依赖矩阵
    % 输出：最终缓存集合 B_Final

    fprintf('    执行 RSU 容量约束修正算法...\n');
    tic;

    num_RSUs = length(RSUs);
    B_final = B_MWC; % 初始化为 MWC 结果

    % 步骤1：按 RSU 独立处理容量约束
    for r = 1:num_RSUs
        % 找出该 RSU 在 B_final 中的瓦片
        RSU_tiles = B_final([tiles(B_final).RSU_id] == r);

        if isempty(RSU_tiles)
            continue;
        end

        % 计算总大小
        total_size = sum([tiles(RSU_tiles).size]);

        % 如果超容量，需要削减
        if total_size > RSUs(r).capacity
            fprintf('      RSU %d 容量超限：%d > %d，需要削减\n', ...
                    r, total_size, RSUs(r).capacity);

            % 削减策略：按效用密度降序贪婪选择
            B_final = prune_RSU_tiles(params, B_final, RSU_tiles, r, ...
                                       net_profit, tiles, RSUs);
        end
    end

    % 步骤2：迭代修正层级依赖违规
    max_iterations = 10;
    for iter = 1:max_iterations
        % 检查依赖违规
        violations = find_dependency_violations(B_final, tiles, dependency_matrix);

        if isempty(violations)
            fprintf('      第 %d 次迭代：无依赖违规，修正完成\n', iter);
            break;
        end

        fprintf('      第 %d 次迭代：发现 %d 处依赖违规\n', iter, length(violations));

        % 修正依赖违规
        B_final = fix_dependency_violations(params, B_final, violations, ...
                                            net_profit, tiles, dependency_matrix);

        % 重新检查容量约束
        B_final = recheck_capacity_constraints(params, B_final, net_profit, tiles, RSUs);

        % 如果达到最大迭代次数
        if iter == max_iterations
            fprintf('      达到最大迭代次数 %d，强制终止依赖修正\n', max_iterations);
        end
    end

    % 步骤3：最终验证
    is_feasible = validate_final_solution(B_final, tiles, RSUs, dependency_matrix);

    if is_feasible
        fprintf('      最终缓存集合验证通过\n');
    else
        fprintf('      警告：最终缓存集合验证失败，但算法继续\n');
    end

    % 显示最终统计
    display_final_stats(B_final, B_MWC, net_profit, tiles, RSUs);

    algorithm_time = toc;
    fprintf('      算法运行时间：%.4f 秒\n', algorithm_time);
end

%% 削减 RSU 瓦片（按效用密度贪婪选择）
function B_final = prune_RSU_tiles(params, B_final, RSU_tiles, RSU_id, ...
                                   net_profit, tiles, RSUs)
    % 削减超容量 RSU 的瓦片，按效用密度降序贪婪选择

    fprintf('        对 RSU %d 执行贪婪削减...\n', RSU_id);

    % 提取该 RSU 的瓦片信息
    tile_indices = RSU_tiles;
    tile_sizes = [tiles(tile_indices).size];
    tile_profits = net_profit(tile_indices);

    % 计算效用密度
    utility_density = tile_profits ./ tile_sizes;

    % 按效用密度降序排序
    [sorted_density, sort_order] = sort(utility_density, 'descend');
    sorted_indices = tile_indices(sort_order);
    sorted_sizes = tile_sizes(sort_order);

    % 贪婪选择直到容量限制
    capacity = RSUs(RSU_id).capacity;
    selected_indices = [];
    total_selected_size = 0;

    for i = 1:length(sorted_indices)
        tile_idx = sorted_indices(i);
        tile_size = sorted_sizes(i);

        if total_selected_size + tile_size <= capacity
            selected_indices = [selected_indices, tile_idx];
            total_selected_size = total_selected_size + tile_size;
        else
            % 跳过该瓦片（容量不足）
            fprintf('          跳过瓦片 %d（大小 %d，密度 %.4f）\n', ...
                    tile_idx, tile_size, sorted_density(i));
        end
    end

    % 从 B_final 中移除未选中的瓦片
    removed_indices = setdiff(tile_indices, selected_indices);
    B_final = setdiff(B_final, removed_indices);

    fprintf('          原始 %d 瓦片，选中 %d 瓦片，移除 %d 瓦片\n', ...
            length(tile_indices), length(selected_indices), length(removed_indices));
    fprintf('          总大小：%d -> %d（容量：%d）\n', ...
            sum(tile_sizes), total_selected_size, capacity);
end

%% 查找依赖违规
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
function B_final = recheck_capacity_constraints(params, B_final, net_profit, tiles, RSUs)
    % 在修正依赖后重新检查容量约束

    num_RSUs = length(RSUs);

    for r = 1:num_RSUs
        RSU_tiles = B_final([tiles(B_final).RSU_id] == r);

        if isempty(RSU_tiles)
            continue;
        end

        total_size = sum([tiles(RSU_tiles).size]);

        if total_size > RSUs(r).capacity
            % 再次削减
            B_final = prune_RSU_tiles(params, B_final, RSU_tiles, r, ...
                                      net_profit, tiles, RSUs);
        end
    end
end

%% 验证最终解决方案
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
function display_final_stats(B_final, B_MWC, net_profit, tiles, RSUs)
    % 显示最终缓存集合的统计信息

    fprintf('\n最终缓存集合统计：\n');

    % 基本统计
    fprintf('  瓦片数量：%d（原始 MWC：%d）\n', length(B_final), length(B_MWC));

    % 效用比较
    final_utility = sum(net_profit(B_final));
    MWC_utility = sum(net_profit(B_MWC));
    utility_loss = MWC_utility - final_utility;

    fprintf('  系统效用：%.4f（MWC：%.4f，损失：%.4f）\n', ...
            final_utility, MWC_utility, utility_loss);

    % 按层级统计
    layer_counts = zeros(1, 4);
    layer_utility = zeros(1, 4);
    layer_size = zeros(1, 4);

    for i = B_final
        layer = tiles(i).layer;
        layer_counts(layer) = layer_counts(layer) + 1;
        layer_utility(layer) = layer_utility(layer) + net_profit(i);
        layer_size(layer) = layer_size(layer) + tiles(i).size;
    end

    fprintf('  按层级分布：\n');
    for layer = 1:4
        if layer_counts(layer) > 0
            fprintf('    L%d: %d 瓦片，效用 %.4f，总大小 %d\n', ...
                    layer, layer_counts(layer), layer_utility(layer), layer_size(layer));
        end
    end

    % 按 RSU 统计
    fprintf('  按 RSU 分布：\n');
    for r = 1:min(5, length(RSUs)) % 显示前5个 RSU
        RSU_tiles = B_final([tiles(B_final).RSU_id] == r);
        if ~isempty(RSU_tiles)
            total_size = sum([tiles(RSU_tiles).size]);
            total_utility = sum(net_profit(RSU_tiles));
            fprintf('    RSU %d: %d 瓦片，大小 %d/%d，效用 %.4f\n', ...
                    r, length(RSU_tiles), total_size, RSUs(r).capacity, total_utility);
        end
    end

    % 命中率估计（基于流行度）
    if ~isempty(B_final)
        avg_popularity = mean([tiles(B_final).popularity]);
        fprintf('  平均流行度：%.4f\n', avg_popularity);
    end

    % 显示部分最终选中的瓦片
    fprintf('  前10个最终选中瓦片：\n');
    for idx = 1:min(10, length(B_final))
        i = B_final(idx);
        fprintf('    瓦片 %d (L%d,RSU%d): 收益 %.4f，大小 %d，流行度 %.4f\n', ...
                i, tiles(i).layer, tiles(i).RSU_id, ...
                net_profit(i), tiles(i).size, tiles(i).popularity);
    end
end

%% 辅助函数：验证闭合性（复用 MWC 算法中的函数）
function is_closed = verify_closure(B_final, dependency_matrix)
    % 验证集合是否为闭合子图

    is_closed = true;

    for i = B_final
        successors = find(dependency_matrix(i, :));
        for j = successors
            if ~ismember(j, B_final)
                is_closed = false;
                return;
            end
        end
    end
end