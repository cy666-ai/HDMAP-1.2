分层高精地图 RSU 缓存 Matlab 实验代码
==========================================

基于论文第1-3章，完整实现分层高精地图 RSU 预测性缓存算法

更新日志（2026-04-07）
----------------------
1. 所有函数已拆分为独立的 .m 文件，文件名与函数名一致，便于调用和管理
2. 罗马市区地图的 RSU 分布改为使用 HM_Map.m 中的真实坐标数据
3. 修复了可能导致命中率大于1的概率计算问题
4. 修复了 save_results_to_file.m 中的中文编码问题（改为英文字段名）
5. 修复了 dinic_algorithm.m 和 edmonds_karp_algorithm.m 不完整的问题

重要提示：原始多函数文件已备份到 backup/ 目录

文件清单
--------
1. main_RSU_caching.m          - 主脚本，调用所有独立函数
2. test_RSU_caching.m          - 测试脚本（可选）

核心函数（独立文件）：
3. initialize_RSUs.m          - 初始化RSU集合（使用HM_Map.m真实坐标）
4. initialize_vehicles.m      - 初始化车辆集合
5. initialize_tiles.m         - 初始化瓦片库
6. build_dependency_matrix.m  - 构建层级依赖矩阵
7. initialize_cache_state.m   - 初始化缓存状态
8. initialize_traffic_engine.m - 初始化交通流仿真引擎
9. initialize_results.m       - 初始化结果记录
10. calculate_download_probability.m - 速度感知概率分布计算
11. calculate_net_profit.m    - 计算瓦片净预期收益
12. MWC_algorithm.m           - 最大权值闭合子图算法
13. capacity_constraint_algorithm.m - RSU容量约束修正算法
14. process_requests.m        - 处理车辆请求，统计命中率
15. update_cache_state.m      - 更新缓存状态
16. generate_requests.m       - 生成车辆请求序列
17. update_traffic.m          - 更新交通流
18. evaluate_comparison_algorithms.m - 对比算法评估
19. record_results.m          - 记录结果
20. calculate_final_metrics.m - 计算最终指标
21. generate_visualizations.m - 生成可视化图表
22. save_results_to_file.m    - 保存结果到文件

辅助算法函数：
23. dinic_algorithm.m         - Dinic最大流算法
24. edmonds_karp_algorithm.m  - Edmonds-Karp最大流算法
25. 以及其他80+个辅助函数...

数据文件：
26. HM_Map.m                  - 罗马市区RSU真实坐标数据
27. backup/                   - 原始多函数文件备份

快速开始（使用独立函数版本）
----------------------------
1. 确保所有 .m 文件在同一目录
2. 在 Matlab 中设置当前目录到该文件夹
3. 运行主脚本：
   >> main_RSU_caching

注意：如需使用原始整合版本，请从 backup/ 目录复制 RSU_caching_integrated.m 到当前目录

参数配置
--------
所有参数在 main_RSU_caching.m 开头部分可配置：

1. 路网与 RSU 参数
   - RSU_count: RSU 数量（默认33，罗马地图，使用 HM_Map.m 中的真实坐标）
   - RSU_radius: RSU 通信半径（米）
   - map_block_count: 地图区块数
   *注意：RSU 坐标现使用 HM_Map.m 中的真实罗马市区坐标，如果 RSU_count 大于33，将自动调整为33*

2. 高精地图分层参数
   - layer_count: 层级数量（4层）
   - layer_names: 层级名称
   - layer_dependency: 层级依赖矩阵

3. 车辆与交通流参数
   - vehicle_count: 车辆总数
   - time_slot_total: 时间片总数
   - vehicle_speed_mean: 平均速度

4. RSU 缓存参数
   - RSU_cache_capacity: 缓存容量
   - tile_size: 各层级瓦片大小

5. 成本与收益参数
   - cloud_download_cost: 云端下载成本
   - cache_cost: 缓存成本
   - tile_reward: 瓦片下载收益

核心算法实现
------------
1. 速度感知概率分布计算（论文第2章）
   - 基于车辆速度、停留时间、吞吐量
   - 实现定理1（全概率公式）与推论1（卷积简化）

2. 最大权值闭合子图算法（论文算法1）
   - 构建源点-汇点有向图
   - 添加收益边、成本边、依赖边
   - 使用 Dinic/Edmonds-Karp 算法求解最小割/最大流

3. RSU容量约束修正算法（论文算法2）
   - 计算效用密度（权值/容量）
   - 按贪婪策略削减超限缓存
   - 迭代修正层级依赖违规

4. 对比算法实现
   - LRU（最近最少使用）
   - FIFO（先进先出）
   - Random（随机缓存）
   - MAMAB 算法

输出结果
--------
1. 量化数据输出
   - 各时间片缓存命中率
   - 系统总效用、平均传输延迟
   - RSU 缓存利用率、算法运行时间

2. 可视化图表
   - 命中率随时间片变化曲线
   - 各算法性能对比柱状图
   - RSU 缓存利用率热力图
   - 瓦片层级分布图
   - 系统效用随时间变化曲线
   - 罗马地图 RSU 分布示意图

3. 文件输出
   - .mat 文件保存完整结果
   - Excel 文件保存表格数据
   - .fig 和 .png 文件保存图表

代码特点
--------
1. 完整复现论文1-3章核心内容
2. 严格遵循论文公式、符号、流程
3. 所有参数可配置，便于实验调整
4. 包含完整注释，逻辑清晰
5. 模块化设计，易于扩展
6. 自动生成可视化结果

运行时间
--------
- 完整仿真（100时间片，33 RSU，200车辆）：约5-10分钟
- 可通过减少参数加快运行：
  >> 修改 main_RSU_caching.m 中的参数
  >> params.time_slot_total = 20; % 减少时间片
  >> params.RSU_count = 10; % 减少 RSU 数量
  >> params.vehicle_count = 50; % 减少车辆数量

验证与测试
----------
1. 运行测试脚本验证基本功能：
   >> test_RSU_caching

2. 检查算法输出：
   - 依赖约束是否满足
   - 容量约束是否满足
   - 命中率是否合理

3. 与论文结果对比：
   - 本文算法应优于对比算法
   - 命中率随时间逐渐提高
   - 高层级瓦片缓存比例适当

注意事项
--------
1. 首次运行可能较慢，因需要初始化所有数据结构
2. 可视化图表会显示在 Figure 窗口中
3. 结果文件保存在当前目录，文件名包含时间戳
4. 确保有足够磁盘空间保存结果文件
5. 推荐使用 Matlab R2021b 或更高版本
6. 概率计算已限制在[0,1]范围内，防止命中率大于1的情况
7. RSU 坐标使用真实数据，车辆初始位置在罗马市区范围内随机分布
8. 所有函数已拆分为独立文件，如需原始多函数版本，请查看 backup/ 目录

联系与支持
----------
代码基于论文《分层高精地图 RSU 预测性缓存》第1-3章实现
如有问题，请参考论文原文或检查代码注释

版本：1.1
更新日期：2026-04-07
更新内容：函数拆分、HM_Map坐标集成、命中率修复、编码问题修复