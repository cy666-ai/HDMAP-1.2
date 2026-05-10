function delay = calculate_hit_delay(tile, RSU, params)
    % 计算命中时的传输延迟

    % 延迟与瓦片大小成正比，与 RSU 吞吐量成反比
    base_delay = tile.size * 0.1; % 基础延迟系数

    % RSU 负载影响
    load_factor = 1 + (RSU.used_capacity / RSU.capacity) * 0.5;

    % 最终延迟
    delay = base_delay * load_factor;

    % 添加随机抖动
    delay = delay * (0.9 + 0.2 * rand());
end

%% 辅助函数：计算未命中延迟
