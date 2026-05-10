function delay = calculate_miss_delay(tile, params)
    % 计算未命中时的传输延迟（回源到云端）

    % 云端延迟更高
    base_delay = tile.size * 1.0; % 云端基础延迟系数

    % 网络延迟波动
    network_factor = 1 + rand() * 0.5; % 0-50% 波动

    % 最终延迟
    delay = base_delay * network_factor;
end

%% 辅助函数：计算命中效用
