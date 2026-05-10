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