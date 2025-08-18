#!/bin/bash
# 保存为 robust_unzip.sh
# 专门处理包含空格和特殊字符的文件名,
# 运行方式：                     ./robust_unzip.sh ZIP目录  并行数

datadir="$1"
ncores="$2"

# 创建解压目录
mkdir -p SLC_VV

echo "开始解压文件 (处理特殊字符)..."

# 使用稳健的find和while循环
find "$datadir" -type f -name "*.zip" -print0 | while IFS= read -r -d $'\0' zipfile; do
    # 获取文件名（不含路径）
    filename=$(basename "$zipfile")
    
    # 创建安全的目标目录名（移除特殊字符）
    safename=$(echo "$filename" | sed 's/[^a-zA-Z0-9._-]//g' | sed 's/\.zip$//')
    safedir="SLC_VV/${safename}.SAFE"
    
    # 如果已存在则跳过
    if [ -d "$safedir" ]; then
        echo "跳过: $filename (已存在)"
        continue
    fi
    
    echo "解压: $filename"
    
    # 创建临时目录
    tempdir=$(mktemp -d)
    
    # 解压到临时目录
    unzip -q "$zipfile" -d "$tempdir"
    
    # 查找解压后的SAFE目录
    extracted_safe=$(find "$tempdir" -type d -name "*.SAFE" -print -quit)
    
    if [ -n "$extracted_safe" ]; then
        # 移动并重命名目标目录
        mv "$extracted_safe" "$safedir"
        
        # 仅保留VV极化数据
        find "$safedir" -type f \( -name "*hh*" -o -name "*hv*" -o -name "*vh*" \) -delete
    else
        echo "警告: $filename 未解压出SAFE目录"
    fi
    
    # 清理临时目录
    rm -rf "$tempdir"
    
    # 控制并行度
    ((count++))
    if ((count % ncores == 0)); then
        wait
    fi
done

echo "解压完成! 处理了 $count 个文件"
