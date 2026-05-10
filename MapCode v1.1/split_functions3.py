#!/usr/bin/env python3
"""
将MATLAB文件中的每个函数拆分到单独的.m文件中。

使用精确的正则表达式匹配函数名。
"""

import os
import re
import sys

def extract_functions_from_file(file_path):
    """从MATLAB文件中提取所有函数定义。

    返回列表，每个元素为 (函数名, 函数代码, 起始行号)。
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

            # 提取函数名
            # 尝试匹配带输出参数的情况：function [out] = name(... 或 function out = name(...
            match = re.search(r'function\s+(?:\[[^\]]+\]|\w+)\s*=\s*(\w+)\s*\(', line)
            if match:
                func_name = match.group(1)
            else:
                # 尝试匹配无输出参数的情况：function name(...
                match = re.search(r'function\s+(\w+)\s*\(', line)
                if match:
                    func_name = match.group(1)
                else:
                    # 备用：提取 function 后的第一个单词（可能被注释干扰）
                    # 移除注释
                    clean_line = line.split('%')[0]
                    match = re.search(r'function\s+(\w+)', clean_line)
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
        if file.endswith('.m') and file not in ['split_functions.py', 'split_functions2.py', 'split_functions3.py']:
            matlab_files.append(file)

    print(f"Found {len(matlab_files)} MATLAB files")

    # 创建输出目录
    output_dir = os.path.join(current_dir, 'split_functions')
    if not os.path.exists(output_dir):
        os.makedirs(output_dir)

    seen_functions = {}
    total_functions = 0
    skipped_duplicates = 0

    for file in matlab_files:
        file_path = os.path.join(current_dir, file)
        print(f"Processing file: {file}")

        functions = extract_functions_from_file(file_path)
        print(f"  Found {len(functions)} functions")

        for func_name, func_code, start_line in functions:
            # 检查是否已存在同名函数
            if func_name in seen_functions:
                existing_file, existing_code = seen_functions[func_name]
                # 比较代码是否相同
                if func_code.strip() == existing_code.strip():
                    print(f"  Skipping duplicate function (identical code): {func_name}")
                else:
                    # 代码不同，生成唯一名称
                    new_name = f"{func_name}_{file.replace('.m', '')}"
                    print(f"  Function {func_name} has different code, renaming to {new_name}")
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
            print(f"  Saved function: {func_name}.m (from {file}:{start_line})")

    print(f"\nDone!")
    print(f"Extracted {total_functions} unique functions")
    print(f"Skipped {skipped_duplicates} duplicates")
    print(f"Output directory: {output_dir}")

    # 生成一个添加路径的脚本
    path_script = os.path.join(current_dir, 'add_split_functions_to_path.m')
    with open(path_script, 'w', encoding='utf-8') as f:
        f.write(f"% Add the split functions directory to MATLAB path\n")
        f.write(f"addpath('{output_dir}');\n")
        f.write(f"savepath;\n")  # optional: save path
        f.write(f"disp('Added split functions directory to path');\n")

    print(f"\nCreated path addition script: {path_script}")
    print("Run this script in MATLAB to use the split functions.")

if __name__ == '__main__':
    main()