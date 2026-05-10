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
