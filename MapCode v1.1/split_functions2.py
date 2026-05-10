#!/usr/bin/env python3
"""
将MATLAB文件中的每个函数拆分到单独的.m文件中。

改进版本：逐行解析，正确处理函数名提取。
"""

import os
import re
import sys

def extract_functions_from_file(file_path):
    """从MATLAB文件中提取所有函数定义。

    返回列表，每个元素为 (函数名, 函数代码)。
    """
    with open(file_path, 'r', encoding='utf-8') as f:
        lines = f.readlines()

    functions = []
    current_func = []
    in_function = False
    func_name = None
    start_line = 0

    for i, line in enumerate(lines):
        stripped = line.strip()

        # 检测函数开始
        if stripped.startswith('function'):
            # 如果已经在函数中，保存前一个函数
            if in_function:
                if func_name:
                    functions.append((func_name, ''.join(current_func), start_line))
                current_func = []
                func_name = None

            # 开始新函数
            in_function = True
            start_line = i + 1
            current_func.append(line)

            # 尝试从该行提取函数名
            # 模式：function [out] = name(... 或 function name(...
            # 查找 function 之后的第一个单词，忽略 [output] 部分
            match = re.search(r'function\s+(?:\[[^\]]+\]\s*|\w+\s*)?(\w+)\s*\(', line)
            if match:
                func_name = match.group(1)
            else:
                # 备用模式：function 后直接跟名字（无括号）
                match = re.search(r'function\s+(?:\[[^\]]+\]\s*|\w+\s*)?(\w+)', line)
                if match:
                    func_name = match.group(1)
                else:
                    func_name = f"unknown_{start_line}"
        elif in_function:
            # 检查是否遇到下一个函数（但当前行不以function开头）
            # 如果该行包含 'function' 但不是以它开头？忽略这种情况
            current_func.append(line)
        # 否则，不在函数中，忽略

    # 处理文件末尾的最后一个函数
    if in_function and func_name:
        functions.append((func_name, ''.join(current_func), start_line))

    return functions

def main():
    current_dir = os.getcwd()

    # 收集所有.m文件
    matlab_files = []
    for file in os.listdir(current_dir):
        if file.endswith('.m') and file not in ['split_functions.py', 'split_functions2.py']:
            matlab_files.append(file)

    print(f"找到 {len(matlab_files)} 个MATLAB文件")

    # 创建输出目录
    output_dir = os.path.join(current_dir, 'split_functions')
    if not os.path.exists(output_dir):
        os.makedirs(output_dir)

    seen_functions = {}
    total_functions = 0
    skipped_duplicates = 0

    for file in matlab_files:
        file_path = os.path.join(current_dir, file)
        print(f"处理文件: {file}")

        functions = extract_functions_from_file(file_path)
        print(f"  找到 {len(functions)} 个函数")

        for func_name, func_code, start_line in functions:
            # 检查是否已存在同名函数
            if func_name in seen_functions:
                existing_file, existing_code = seen_functions[func_name]
                # 比较代码是否相同
                if func_code.strip() == existing_code.strip():
                    print(f"  跳过重复函数（相同代码）: {func_name}")
                else:
                    # 代码不同，生成唯一名称
                    new_name = f"{func_name}_{file.replace('.m', '')}"
                    print(f"  函数 {func_name} 代码不同，重命名为 {new_name}")
                    func_name = new_name
                    # 继续处理
                skipped_duplicates += 1
                continue

            # 保存函数到单独的文件
            output_file = os.path.join(output_dir, f"{func_name}.m")
            # 如果文件已存在（由于重命名），添加后缀
            counter = 1
            while os.path.exists(output_file):
                output_file = os.path.join(output_dir, f"{func_name}_{counter}.m")
                counter += 1

            with open(output_file, 'w', encoding='utf-8') as f:
                f.write(func_code)

            seen_functions[func_name] = (file, func_code)
            total_functions += 1
            print(f"  保存函数: {func_name}.m (来自 {file}:{start_line})")

    print(f"\n完成!")
    print(f"总共提取 {total_functions} 个唯一函数")
    print(f"跳过 {skipped_duplicates} 个重复函数")
    print(f"输出目录: {output_dir}")

    # 生成一个添加路径的脚本
    path_script = os.path.join(current_dir, 'add_split_functions_to_path.m')
    with open(path_script, 'w', encoding='utf-8') as f:
        f.write(f"% 将拆分后的函数目录添加到MATLAB路径\n")
        f.write(f"addpath('{output_dir}');\n")
        f.write(f"savepath;\n")  # 可选：保存路径
        f.write(f"disp('已添加拆分函数目录到路径');\n")

    print(f"\n已创建路径添加脚本: {path_script}")
    print("在MATLAB中运行此脚本以使用拆分后的函数。")

if __name__ == '__main__':
    main()