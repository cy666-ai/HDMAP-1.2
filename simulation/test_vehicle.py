#!/usr/bin/env python
"""
测试车辆移动逻辑，不依赖matplotlib
"""

import sys
import os
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from simulator import SimulationEngine

def test_vehicle_movement():
    """测试车辆移动"""
    print("=" * 60)
    print("测试车辆移动逻辑")
    print("=" * 60)

    try:
        # 创建仿真引擎
        engine = SimulationEngine()
        print(f"引擎创建成功: {len(engine.vehicles)} 辆车, {len(engine.rsus)} 个RSU")

        # 显示初始车辆位置
        print("\n初始车辆位置:")
        for i, vehicle in enumerate(engine.vehicles):
            if i < 5:  # 只显示前5辆车
                print(f"  车辆 {vehicle.vid}: ({vehicle.x:.6f}, {vehicle.y:.6f}), 速度 {vehicle.speed_kmh:.1f} km/h, 完成: {vehicle.is_finished()}")

        # 执行10个时间步
        print("\n执行10个时间步:")
        for step in range(10):
            print(f"\n--- 第 {step+1} 步 ---")
            active = engine.step()
            if not active:
                print("仿真结束")
                break

            # 显示车辆位置变化
            moved_count = 0
            for i, vehicle in enumerate(engine.vehicles):
                if i < 3:  # 只显示前3辆车
                    print(f"  车辆 {vehicle.vid}: ({vehicle.x:.6f}, {vehicle.y:.6f}), 完成: {vehicle.is_finished()}")
                    if not vehicle.is_finished():
                        moved_count += 1

            print(f"  移动中的车辆: {moved_count}/{len(engine.vehicles)}")

        print("\n测试完成!")

    except Exception as e:
        print(f"测试失败: {e}")
        import traceback
        traceback.print_exc()
        return False

    return True

if __name__ == "__main__":
    test_vehicle_movement()