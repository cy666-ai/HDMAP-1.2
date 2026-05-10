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
