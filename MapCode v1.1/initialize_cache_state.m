function cache_state = initialize_cache_state(params, RSUs, tiles)
    % 初始化缓存状态矩阵
    fprintf('  初始化缓存状态...\n');

    num_RSUs = length(RSUs);
    num_tiles = length(tiles);

    % 缓存状态矩阵：RSU × 瓦片，1 表示缓存，0 表示未缓存
    cache_state = zeros(num_RSUs, num_tiles);

    % 初始化每个 RSU 的缓存状态（空）
    for i = 1:num_RSUs
        RSUs(i).cached_tiles = [];
        RSUs(i).used_capacity = 0;
    end

    fprintf('    缓存状态矩阵：%d×%d\n', size(cache_state,1), size(cache_state,2));
end

%% 2.6 初始化交通流仿真引擎
