function factor = calculate_speed_factor(speed)
    % 计算速度对下载概率的影响因子
    % 高速移动时下载概率降低

    % Sigmoid 函数：速度越高，因子越小
    factor = 1 / (1 + exp(0.1 * (speed - 60))); % 60 km/h 为转折点
end

%% 辅助函数：计算连接概率
