function display_net_profit_stats(net_profit, tiles)
    % 显示净收益统计信息

    fprintf('\n净预期收益统计：\n');

    % 整体统计
    fprintf('  整体统计：\n');
    fprintf('    最小值：%.4f，最大值：%.4f\n', min(net_profit), max(net_profit));
    fprintf('    平均值：%.4f，中位数：%.4f\n', mean(net_profit), median(net_profit));
    fprintf('    标准差：%.4f\n', std(net_profit));

    % 正收益 vs 负收益统计
    positive_profits = net_profit(net_profit > 0);
    negative_profits = net_profit(net_profit <= 0);

    fprintf('  正收益瓦片：%d/%d (%.1f%%)\n', ...
            length(positive_profits), length(net_profit), ...
            length(positive_profits)/length(net_profit)*100);

    if ~isempty(positive_profits)
        fprintf('    平均正收益：%.4f，最大正收益：%.4f\n', ...
                mean(positive_profits), max(positive_profits));
    end

    if ~isempty(negative_profits)
        fprintf('    平均负收益：%.4f，最小负收益：%.4f\n', ...
                mean(negative_profits), min(negative_profits));
    end

    % 按层级统计
    fprintf('  按层级统计：\n');
    layers = unique([tiles.layer]);
    for layer = layers
        layer_indices = find([tiles.layer] == layer);
        layer_profits = net_profit(layer_indices);

        positive_count = sum(layer_profits > 0);
        total_count = length(layer_profits);

        fprintf('    L%d: 瓦片 %d，正收益 %d (%.1f%%)，平均收益 %.4f\n', ...
                layer, total_count, positive_count, ...
                positive_count/total_count*100, mean(layer_profits));
    end

    % 按收益分箱统计
    fprintf('  按收益范围统计：\n');
    bins = [-inf, -10, -5, -1, 0, 1, 5, 10, inf];
    bin_labels = {'<-10', '-10~-5', '-5~-1', '-1~0', '0~1', '1~5', '5~10', '>10'};

    for b = 1:length(bins)-1
        lower = bins(b);
        upper = bins(b+1);

        if b == 1
            indices = find(net_profit <= upper);
        elseif b == length(bins)-1
            indices = find(net_profit > lower);
        else
            indices = find(net_profit > lower & net_profit <= upper);
        end

        if ~isempty(indices)
            fprintf('    %s: %d 瓦片 (%.1f%%)\n', ...
                    bin_labels{b}, length(indices), ...
                    length(indices)/length(net_profit)*100);
        end
    end
end

%% 辅助函数：计算效用密度
