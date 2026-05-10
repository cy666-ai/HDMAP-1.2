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
