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
