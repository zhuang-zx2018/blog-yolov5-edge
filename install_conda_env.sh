#!/bin/bash

# 1. 创建并激活环境
echo "正在创建 Conda 环境..."
conda env create -f yolo_wsl.yaml

# 激活环境需要特殊的 shell 处理，这里使用 run 方式更稳妥
# 或者提示用户手动激活，这里演示直接用环境中的 pip 安装

# 2. 获取新环境的 pip 路径 (假设安装在默认路径)
# 也可以先激活： source ~/anaconda3/etc/profile.d/conda.sh && conda activate yolo_wsl

echo "正在安装 rknn-toolkit2..."
# 使用 conda run 在指定环境内执行命令，无需显式激活
conda run -n yolo_wsl pip install rknn-toolkit2/rknn-toolkit2/packages/x86_64/rknn_toolkit2-2.3.2-cp310-cp310-manylinux_2_17_x86_64.manylinux2014_x86_64.whl

echo "安装完成！请运行 'conda activate yolo_wsl' 进入环境。"
