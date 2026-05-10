function display_probability_stats(prob_matrix, RSUs, tiles)
    % 显示概率矩阵的统计信息

    num_RSUs = size(prob_matrix, 1);
    num_tiles = size(prob_matrix, 2);

    fprintf('\n下载概率统计：\n');

    % 整体统计
    non_zero = prob_matrix(prob_matrix > 0);
    if ~isempty(non_zero)
        fprintf('  非零概率：%d/%d (%.1f%%)\n', ...
                length(non_zero), numel(prob_matrix), ...
                length(non_zero)/numel(prob_matrix)*100);
        fprintf('  概率范围：[%.4f, %.4f]\n', min(non_zero), max(non_zero));
        fprintf('  平均值：%.4f，中位数：%.4f\n', mean(non_zero), median(non_zero));
    end

    % 按 RSU 统计
    fprintf('  按 RSU 统计：\n');
    for r = 1:min(5, num_RSUs) % 显示前5个 RSU
        RSU_probs = prob_matrix(r, :);
        RSU_non_zero = RSU_probs(RSU_probs > 0);
        if ~isempty(RSU_non_zero)
            fprintf('    RSU %d: 非零 %d，平均 %.4f\n', ...
                    r, length(RSU_non_zero), mean(RSU_non_zero));
        end
    end

    % 按层级统计
    fprintf('  按瓦片层级统计：\n');
    for layer = 1:4
        layer_tiles = find([tiles.layer] == layer);
        if ~isempty(layer_tiles)
            layer_probs = prob_matrix(:, layer_tiles);
            layer_non_zero = layer_probs(layer_probs > 0);
            if ~isempty(layer_non_zero)
                fprintf('    L%d: 瓦片 %d，平均概率 %.4f\n', ...
                        layer, length(layer_tiles), mean(layer_non_zero));
            end
        end
    end
end