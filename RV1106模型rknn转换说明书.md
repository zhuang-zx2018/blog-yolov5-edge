# yolo转换.rknn说明书

本文档指导如何将导出的 ONNX 模型转换为瑞芯微 (Rockchip) NPU 支持的 `.rknn` 模型。目标平台为 RV1106。

## 1. 转换环境搭建

RKNN 模型转换工作**必须在 PC 端 (Linux/WSL2)** 完成，因为转换工具需要 x86 架构的算力支持。

### 1.1 激活环境

请使用您现有的 WSL2 开发环境 `yolo_wsl`：

Bash

```
# 激活环境
conda activate yolo_wsl

# 安装转换脚本所需的额外基础依赖 (如果尚未安装)
pip install pyyaml onnx onnxslim
```

### 1.2 安装 RKNN Toolkit2 

### (若用了一键安装命令install_conda_env.sh则可跳过)

请在 `YOLOv5WorkSpace/rknn-toolkit2/packages/x86_64/` 目录下找到安装包。

> **⚠️ 关键区别**：
>
> - **PC 端转换 (当前步骤)**：必须安装 **x86_64** 版本的 whl 包。
> - **板端部署 (后续步骤)**：RV1106 板子上才需要 arm64 包。请勿混淆。

**安装命令：**

```
# 一键安装yolo_wsl conda 环境

cd YOLOv5WorkSpace
# 赋予脚本执行权限
chmod +x install_conda_env.sh
# 运行安装脚本 (会自动创建名为 yolo_wsl 的环境)
./install_conda_env.sh
conda activate yolo_wsl
```

或手动安装：

Bash

```
# 进入存放 x86 whl 的目录
cd rknn-toolkit2/packages/x86_64/

# 安装 x86_64 版本的 wheel 包 (文件名以实际版本为准，例如 2.3.2)
pip install rknn_toolkit2-2.3.2-cp310-cp310-manylinux_2_17_x86_64.manylinux2014_x86_64.whl
```

------

## 2. 量化数据准备

为了提升 NPU 推理效率和精度，需要准备量化校准数据。

### 2.1 运行生成脚本

在 `yolo5-edge-build/script` 目录，运行脚本生成图片索引：

Bash

```
# 确保在 yolo5-edge-build/script 目录下
python dump_image_list_rknn.py
```

### 2.2 检查产物

请确认 `data` 文件夹包含以下内容：

- **`image_ref_list_rknn.txt`**：包含校准图片的路径列表。

------

## 3. 模型转换 (ONNX -> RKNN)

### 3.1 配置文件检查 (`config_rknn.yaml`)

在执行转换前，请务必检查 `config_rknn.yaml` 文件的以下关键项：

- **输出节点名称**：必须与 ONNX 导出时指定的名称一致（建议使用 Netron 查看 ONNX 确认）。

  YAML

  ```
  load_onnx:
    outputs: ['output0', 'output1', 'output2'] 
  ```

- **量化算法**：推荐使用 `normal` 以平衡量化效率与精度。

  YAML

  ```
  config:
    quantized_algorithm: "normal" # "normal" | "mmse" | "kl_divergence"
  ```

### 3.2 执行转换命令

请在 `yolo5-edge-train` 目录下执行以下命令：

Bash

```
# 激活环境
conda activate yolo_wsl

# 运行转换脚本
python export_rknn.py \
    --config_path config_rknn.yaml \
    --model_load_path best.onnx \
    --target_platform rv1106 \
    --model_save_path yolov5s_rv1106.rknn
```

### 3.3 转换产物

运行成功后，当前目录下将生成目标模型文件：

- **`yolov5s_rv1106.rknn`**

------

## 4. 下一步操作

拿到生成的 `.rknn` 模型文件后，即完成了模型转换工作。

**后续部署流程：** 请参考文档：**《RV1106 视觉模组接口对接说明书.md》**