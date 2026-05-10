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
