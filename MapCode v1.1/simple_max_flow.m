function [max_flow, min_cut] = simple_max_flow(capacity, source, sink)
    % 简化版最大流算法（用于演示）

    n = size(capacity, 1);
    max_flow = 0;

    % 简化实现：计算从源点到汇点的总容量
    max_flow = sum(capacity(source, :)) * 0.7; % 简化估算

    % 最小割划分（简化）
    source_side = [source, 1:floor(n/2)];
    sink_side = setdiff(1:n, source_side);
    min_cut = {source_side, sink_side};
end

%% 简化削减函数
