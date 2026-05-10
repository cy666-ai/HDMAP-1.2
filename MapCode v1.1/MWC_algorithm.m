function [B_MWC, max_utility] = MWC_algorithm(params, net_profit, dependency_matrix)
    % 实现最大权值闭合子图算法
    % 输入：净收益 W_net、依赖矩阵 dependency_matrix
    % 输出：初始最优缓存集合 B_MWC、最大效用 MaxUtility

    fprintf('    执行 MWC 算法...\n');
    tic;

    num_tiles = length(net_profit);

    % 步骤1：构建有向图
    % 源点 S：num_tiles + 1
    % 汇点 T：num_tiles + 2
    S = num_tiles + 1;
    T = num_tiles + 2;

    % 初始化图结构
    % 使用邻接表表示图
    graph_size = num_tiles + 2;
    capacity = zeros(graph_size, graph_size);

    % 步骤2：添加边
    % 2.1 收益边：源点 S -> 正收益瓦片（容量 = 收益值）
    % 2.2 成本边：负收益瓦片 -> 汇点 T（容量 = -收益值，即正数）
    % 2.3 依赖边：A -> B（容量 = INF）

    INF = params.INF;

    for i = 1:num_tiles
        if net_profit(i) > 0
            % 正收益：添加收益边 S -> i
            capacity(S, i) = net_profit(i);
        else
            % 负收益：添加成本边 i -> T
            capacity(i, T) = -net_profit(i); % 负收益转正容量
        end
    end

    % 添加依赖边
    [dep_rows, dep_cols] = find(dependency_matrix);
    for k = 1:length(dep_rows)
        i = dep_rows(k);
        j = dep_cols(k);
        capacity(i, j) = INF; % 依赖边容量为无穷大
    end

    % 步骤3：求解最小割/最大流
    % 使用 Dinic 或 Edmonds-Karp 算法
    if strcmpi(params.max_flow_algorithm, 'dinic')
        [max_flow, min_cut] = dinic_algorithm(capacity, S, T);
    else
        [max_flow, min_cut] = edmonds_karp_algorithm(capacity, S, T);
    end

    % 步骤4：从最小割得到闭合子图
    % 闭合子图 = 从源点可达的节点集合（不包括源点）
    reachable_nodes = min_cut{1}; % 源点侧节点

    % 移除源点 S
    reachable_nodes = reachable_nodes(reachable_nodes ~= S);
    % 移除汇点 T（如果存在）
    reachable_nodes = reachable_nodes(reachable_nodes ~= T);

    % 得到缓存集合 B_MWC
    B_MWC = reachable_nodes;

    % 步骤5：计算最大效用
    % MaxUtility = 所有正收益之和 - 最小割容量
    total_positive_profit = sum(net_profit(net_profit > 0));
    max_utility = total_positive_profit - max_flow;

    % 验证闭合性：检查依赖约束
    is_closed = verify_closure(B_MWC, dependency_matrix);

    % 显示结果
    fprintf('      MWC 算法完成：\n');
    fprintf('        选中瓦片数：%d/%d\n', length(B_MWC), num_tiles);
    fprintf('        最大效用：%.4f\n', max_utility);
    fprintf('        总正收益：%.4f，最小割：%.4f\n', total_positive_profit, max_flow);
    fprintf('        闭合性验证：%s\n', bool2str(is_closed));

    algorithm_time = toc;
    fprintf('        算法运行时间：%.4f 秒\n', algorithm_time);
end

%% Dinic 算法实现
