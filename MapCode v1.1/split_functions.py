#!/usr/bin/env python3
"""
将MATLAB文件中的每个函数拆分到单独的.m文件中。

该脚本遍历当前目录下所有.m文件，提取每个函数定义，并保存为单独的文件。
如果同一个函数名出现多次，只保留第一个出现的版本（假设它们相同）。
"""

import os
import re
import sys

def extract_functions(file_path):
    """从MATLAB文件中提取所有函数定义。

    返回列表，每个元素为 (函数名, 函数代码, 起始行号)。
    """
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()

    # 使用正则表达式匹配函数定义
    # 匹配格式: function [out1, out2] = func_name(...) 或 function out = func_name(...) 或 function func_name(...)
    pattern = r'^(function\s+(?:\[[^\]]+\]\s*|\w+\s*)?(\w+)\s*\([^)]*\)[^\n]*(?:\n(?:%[^\n]*)?)*)'
    # 由于函数可能跨多行，我们逐行处理会更简单
    lines = content.split('\n')
    functions = []
    i = 0
    while i < len(lines):
        line = lines[i]
        # 检查是否以function开头
        if line.strip().startswith('function'):
            start = i
            # 找到函数结束的位置：下一个以function开头的行，或文件结尾
            j = i + 1
            while j < len(lines) and not lines[j].strip().startswith('function'):
                j += 1
            # 提取函数代码块
            func_lines = lines[start:j]
            func_code = '\n'.join(func_lines)
            # 提取函数名
            # 匹配 function [out] = name 或 function name
            match = re.search(r'function\s+(?:\[[^\]]+\]\s*|\w+\s*)?(\w+)\s*\(', line)
            if match:
                func_name = match.group(1)
                functions.append((func_name, func_code, start+1))
            i = j
        else:
            i += 1
    return functions

def main():
    # 获取当前目录
    current_dir = os.getcwd()

    # 收集所有.m文件（排除可能的脚本文件）
    matlab_files = []
    for file in os.listdir(current_dir):
        if file.endswith('.m') and file != 'split_functions.py':
            matlab_files.append(file)

    print(f"找到 {len(matlab_files)} 个MATLAB文件")

    # 用于跟踪已处理的函数名，避免重复
    seen_functions = set()

    # 创建输出目录（可选）
    output_dir = os.path.join(current_dir, 'split_functions')
    if not os.path.exists(output_dir):
        os.makedirs(output_dir)

    # 统计信息
    total_functions = 0
    skipped_duplicates = 0

    for file in matlab_files:
        file_path = os.path.join(current_dir, file)
        print(f"处理文件: {file}")

        functions = extract_functions(file_path)
        print(f"  找到 {len(functions)} 个函数")

        for func_name, func_code, start_line in functions:
            if func_name in seen_functions:
                print(f"  跳过重复函数: {func_name} (已在之前处理)")
                skipped_duplicates += 1
                continue

            # 保存函数到单独的文件
            output_file = os.path.join(output_dir, f"{func_name}.m")
            # 如果文件已存在（理论上不会，因为我们已经检查了重复）
            if os.path.exists(output_file):
                print(f"  警告: 文件 {output_file} 已存在，覆盖")

            with open(output_file, 'w', encoding='utf-8') as f:
                f.write(func_code)

            seen_functions.add(func_name)
            total_functions += 1
            print(f"  保存函数: {func_name}.m (来自 {file}:{start_line})")

    print(f"\n完成!")
    print(f"总共提取 {total_functions} 个唯一函数")
    print(f"跳过 {skipped_duplicates} 个重复函数")
    print(f"输出目录: {output_dir}")

    # 现在，我们需要更新主脚本以使用这些单独的函数文件。
    # 但为了保持简单，我们暂时只是提取函数。
    # 用户可以手动将输出目录添加到MATLAB路径中。

    # 生成一个添加路径的脚本
    path_script = os.path.join(current_dir, 'add_split_functions_to_path.m')
    with open(path_script, 'w', encoding='utf-8') as f:
        f.write(f"% 将拆分后的函数目录添加到MATLAB路径\n")
        f.write(f"addpath('{output_dir}');\n")
        f.write(f"disp('已添加拆分函数目录到路径');\n")

    print(f"\n已创建路径添加脚本: {path_script}")
    print("在MATLAB中运行此脚本以使用拆分后的函数。")

if __name__ == '__main__':
    main()