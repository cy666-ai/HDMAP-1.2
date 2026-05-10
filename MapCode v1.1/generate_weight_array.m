function weights = generate_weight_array(net_profit)
    % 生成权值数组，用于 MWC 算法
    % 正收益：权值为正，表示选择该瓦片的收益
    % 负成本：权值为负，表示不选择该瓦片的成本

    num_tiles = length(net_profit);
    weights = zeros(1, num_tiles);

    for i = 1:num_tiles
        if net_profit(i) > 0
            % 正收益：选择该瓦片获得收益
            weights(i) = net_profit(i);
        else
            % 负成本：不选择该瓦片节省成本（负收益）
            weights(i) = net_profit(i); % 负值
        end
    end
end