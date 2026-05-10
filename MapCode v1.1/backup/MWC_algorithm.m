%% 最大权值闭合子图 (MWC) 算法
% 实现论文第3章算法1

%% 3.5 MWC 算法求解初始最优缓存集合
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
function [max_flow, min_cut] = dinic_algorithm(capacity, source, sink)
    % Dinic 最大流算法实现
    % 返回最大流值和最小割划分

    n = size(capacity, 1);
    max_flow = 0;

    % 残量网络
    residual = capacity;

    % BFS 构建层次图
    function level = bfs_level_graph(residual, source, sink)
        level = -ones(1, n);
        level(source) = 0;
        queue = source;

        while ~isempty(queue)
            u = queue(1);
            queue(1) = [];

            for v = 1:n
                if residual(u, v) > 0 && level(v) == -1
                    level(v) = level(u) + 1;
                    queue = [queue, v];
                end
            end
        end
    end

    % DFS 寻找增广路
    function flow = dfs_find_path(u, sink, min_capacity, level, iter)
        if u == sink
            flow = min_capacity;
            return;
        end

        for v = iter(u):n
            iter(u) = iter(u) + 1;
            if iter(u) > n
                break;
            end

            if residual(u, v) > 0 && level(v) == level(u) + 1
                new_flow = dfs_find_path(v, sink, min(min_capacity, residual(u, v)), level, iter);
                if new_flow > 0
                    residual(u, v) = residual(u, v) - new_flow;
                    residual(v, u) = residual(v, u) + new_flow;
                    flow = new_flow;
                    return;
                end
            end
        end

        flow = 0;
    end

    % Dinic 主循环
    while true
        level = bfs_level_graph(residual, source, sink);
        if level(sink) == -1
            break; % 没有增广路
        end

        iter = ones(1, n);
        while true
            flow = dfs_find_path(source, sink, inf, level, iter);
            if flow == 0
                break;
            end
            max_flow = max_flow + flow;
        end
    end

    % 计算最小割：从源点可达的节点
    visited = false(1, n);
    queue = source;
    visited(source) = true;

    while ~isempty(queue)
        u = queue(1);
        queue(1) = [];

        for v = 1:n
            if residual(u, v) > 0 && ~visited(v)
                visited(v) = true;
                queue = [queue, v];
            end
        end
    end

    % 最小割划分
    source_side = find(visited);
    sink_side = find(~visited);
    min_cut = {source_side, sink_side};
end

%% Edmonds-Karp 算法实现
function [max_flow, min_cut] = edmonds_karp_algorithm(capacity, source, sink)
    % Edmonds-Karp 最大流算法实现（BFS寻找增广路）

    n = size(capacity, 1);
    max_flow = 0;

    % 残量网络
    residual = capacity;

    % BFS 寻找增广路
    function [parent, found] = bfs_augmenting_path(residual, source, sink)
        parent = zeros(1, n);
        visited = false(1, n);
        queue = source;
        visited(source) = true;

        while ~isempty(queue)
            u = queue(1);
            queue(1) = [];

            if u == sink
                break;
            end

            for v = 1:n
                if residual(u, v) > 0 && ~visited(v)
                    visited(v) = true;
                    parent(v) = u;
                    queue = [queue, v];
                end
            end
        end

        found = visited(sink);
    end

    % Edmonds-Karp 主循环
    while true
        [parent, found] = bfs_augmenting_path(residual, source, sink);
        if ~found
            break;
        end

        % 计算路径最小容量
        path_flow = inf;
        v = sink;
        while v ~= source
            u = parent(v);
            path_flow = min(path_flow, residual(u, v));
            v = u;
        end

        % 更新残量网络
        v = sink;
        while v ~= source
            u = parent(v);
            residual(u, v) = residual(u, v) - path_flow;
            residual(v, u) = residual(v, u) + path_flow;
            v = u;
        end

        max_flow = max_flow + path_flow;
    end

    % 计算最小割：从源点可达的节点
    visited = false(1, n);
    queue = source;
    visited(source) = true;

    while ~isempty(queue)
        u = queue(1);
        queue(1) = [];

        for v = 1:n
            if residual(u, v) > 0 && ~visited(v)
                visited(v) = true;
                queue = [queue, v];
            end
        end
    end

    % 最小割划分
    source_side = find(visited);
    sink_side = find(~visited);
    min_cut = {source_side, sink_side};
end

%% 验证闭合性
function is_closed = verify_closure(B_MWC, dependency_matrix)
    % 验证集合 B_MWC 是否为闭合子图
    % 闭合子图定义：如果节点 i 在集合中，则所有 i 的后继节点也必须在集合中

    is_closed = true;

    for i = B_MWC
        % 找到 i 的所有后继（依赖的节点）
        successors = find(dependency_matrix(i, :));

        for j = successors
            if ~ismember(j, B_MWC)
                is_closed = false;
                return;
            end
        end
    end
end

%% 辅助函数：布尔值转字符串
function str = bool2str(value)
    if value
        str = '通过';
    else
        str = '失败';
    end
end

%% 辅助函数：显示 MWC 算法详细结果
function display_MWC_details(B_MWC, net_profit, tiles, dependency_matrix)
    % 显示 MWC 算法的详细结果

    fprintf('\nMWC 算法详细结果：\n');

    % 缓存集合统计
    fprintf('  缓存集合大小：%d 个瓦片\n', length(B_MWC));

    % 按层级统计
    layer_counts = zeros(1, 4);
    layer_utility = zeros(1, 4);

    for i = B_MWC
        layer = tiles(i).layer;
        layer_counts(layer) = layer_counts(layer) + 1;
        layer_utility(layer) = layer_utility(layer) + net_profit(i);
    end

    fprintf('  按层级分布：\n');
    for layer = 1:4
        fprintf('    L%d: %d 瓦片，效用 %.4f\n', ...
                layer, layer_counts(layer), layer_utility(layer));
    end

    % 效用统计
    selected_profits = net_profit(B_MWC);
    positive_selected = selected_profits(selected_profits > 0);
    negative_selected = selected_profits(selected_profits <= 0);

    fprintf('  效用统计：\n');
    fprintf('    总效用：%.4f\n', sum(selected_profits));
    fprintf('    正收益瓦片：%d，总正收益：%.4f\n', ...
            length(positive_selected), sum(positive_selected));
    fprintf('    负收益瓦片：%d，总负收益：%.4f\n', ...
            length(negative_selected), sum(negative_selected));

    % 依赖关系统计
    dep_count = 0;
    for i = B_MWC
        dep_count = dep_count + sum(dependency_matrix(i, B_MWC));
    end

    fprintf('  内部依赖边：%d\n', dep_count);

    % 显示部分选中的瓦片
    fprintf('  前10个选中瓦片：\n');
    for idx = 1:min(10, length(B_MWC))
        i = B_MWC(idx);
        fprintf('    瓦片 %d (L%d): 收益 %.4f，大小 %d\n', ...
                i, tiles(i).layer, net_profit(i), tiles(i).size);
    end
end

%% 辅助函数：构建图并可视化（调试用）
function visualize_MWC_graph(capacity, B_MWC, net_profit, tiles, S, T)
    % 可视化 MWC 图结构（调试用）

    fprintf('\n图结构可视化（调试）：\n');

    n = size(capacity, 1);
    fprintf('  节点数：%d（包括源点 S 和汇点 T）\n', n);
    fprintf('  边数：%d\n', nnz(capacity));

    % 显示边信息
    [rows, cols, vals] = find(capacity);
    fprintf('  前10条边：\n');
    for k = 1:min(10, length(rows))
        u = rows(k);
        v = cols(k);
        cap = vals(k);

        if u == S
            u_str = 'S';
        elseif u == T
            u_str = 'T';
        else
            u_str = sprintf('%d(L%d)', u, tiles(u).layer);
        end

        if v == S
            v_str = 'S';
        elseif v == T
            v_str = 'T';
        else
            v_str = sprintf('%d(L%d)', v, tiles(v).layer);
        end

        fprintf('    %s -> %s : 容量 %.4f\n', u_str, v_str, cap);
    end

    % 显示选中瓦片的图结构
    if ~isempty(B_MWC)
        fprintf('  选中瓦片在图中的连接：\n');
        for i = B_MWC(1:min(5, length(B_MWC)))
            % 入边
            in_edges = find(capacity(:, i) > 0);
            % 出边
            out_edges = find(capacity(i, :) > 0);

            fprintf('    瓦片 %d (L%d):\n', i, tiles(i).layer);
            fprintf('      入边 %d 条，出边 %d 条\n', ...
                    length(in_edges), length(out_edges));
        end
    end
end