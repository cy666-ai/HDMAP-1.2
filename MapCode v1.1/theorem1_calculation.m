function prob = theorem1_calculation(vehicle, RSU, tile, params)
    % 定理1：基于全概率公式的下载概率计算
    % P(download|v,s,t) = Σ_{r∈R} P(r|v,s) * P(download|r,t)

    % 简化实现：计算车辆在 RSU r 的连接概率 P(r|v,s)
    P_connection = calculate_connection_probability(vehicle, RSU);

    % 计算在连接条件下下载瓦片 t 的概率 P(download|r,t)
    P_download_given_connection = calculate_download_given_connection(RSU, tile);

    % 全概率公式
    prob = P_connection * P_download_given_connection;

    % 贝叶斯修正（考虑历史请求）
    prob = bayesian_update(prob, vehicle, tile);
end

%% 推论1实现：卷积简化计算
