# 📂 YOLOv5WorkSpace 工程文件详解手册

## 1. 工程总览

本工程 `YOLOv5WorkSpace` 是一个集成了算法训练、模型转换（华为 ATC / 瑞芯微 RKNN）及端侧部署代码的综合开发环境。

**核心目录功能映射：**

- **算法训练区** $\rightarrow$ `yolo5-edge-train/` (PyTorch 环境)
- **部署构建区** $\rightarrow$ `yolo5-edge-build/` (C++ 工程、ATC 转换、RKNN 转换脚本中心)
- **SDK 仓库** $\rightarrow$ `rknn-toolkit2/` (瑞芯微官方工具包)
- **文档与参考** $\rightarrow$ 根目录 `*.md` 及 `*.pdf`

------

## 2. 部署构建与转换中心 (`yolo5-edge-build`)

> **定位**：本工程的核心枢纽。它不仅是华为 Hi3516 的 C++ 代码构建目录，同时也是 **RKNN 模型转换脚本** 的实际存放地。

### 2.1 脚本与工具目录 (`script/`)

**⚠️ 重要：** 此目录汇集了模型转换和数据预处理的核心工具。

Plaintext

```
yolo5-edge-build/script/
├── config_rknn.yaml                 # [RKNN配置] ★ 定义目标平台(RV1106)、量化算法(mmse)及节点配置
├── export_rknn.py                   # [RKNN转换] ★ 调用 SDK 将 ONNX 转为 RKNN 的执行脚本
├── dump_image_list_rknn.py          # [RKNN量化] 生成量化所需的 calibration 图片列表
├── best.onnx                        # [中间件] 从训练工程复制过来的原始模型
├── yolov5s_rv1106.rknn              # [产物] 最终转换出的瑞芯微 NPU 模型
├── transferPic.py                   # [工具] ★ 图片格式转换工具。用于将 .jpg 转为 NPU 推理常用的 .bin (NV12/RGB)
└── drawbox.py                       # [工具] ★ 结果可视化。读取板端推理生成的 txt 坐标，在原图上画框验证精度
```

### 2.2 华为 ATC 转换与 C++ 工程

此目录根部包含了适配华为昇腾芯片的构建脚本。

Plaintext

```
yolo5-edge-build/
├── atc_yolov5.sh                    # [OM转换] ★ 封装了华为 ATC 命令，一键将 ONNX 转为 OM (SoC=Hi3516CV610)
├── build.sh                         # [编译] C++ 工程一键编译脚本
├── CMakeLists.txt                   # [构建] 定义 OpenCV、ACL 库路径及编译规则
├── onnx_model/                      # [输入] 存放待转换的 best.onnx (用于 ATC 流程)
├── model/                           # [输出] 存放 ATC 转换生成的 *.om 模型
├── inc/                             # [头文件] C++ 头文件 (.h)
├── src/                             # [源码] C++ 源代码
│   ├── main.cpp                     # 主程序入口，负责业务流程编排
│   ├── model_process.cpp            # ★ 核心：封装 ACL 接口，管理 NPU 内存与推理
│   └── utils.cpp                    # 辅助函数：包含 NMS 后处理、Resize 预处理逻辑
└── out/                             # [产物] 编译生成的可执行文件 (如 board_musl_main)
```

------

## 3. 算法训练工程 (`yolo5-edge-train`)

> **定位**：基于 YOLOv5 源码修改，专注于模型训练与 **NPU 友好的 ONNX 导出**。

Plaintext

```
yolo5-edge-train/
├── data/                            # [数据中心]
│   ├── myset/                       # ★ 自定义数据集存放位置 (images/labels)
│   └── data.yaml                    # ★ 训练配置 (需修改 nc 类别数和路径)
├── models/                          # [模型架构]
│   ├── yolo.py                      # [训练版] 包含解码头，用于计算 Loss
│   └── yolo_onnx.py                 # [导出版] ★ 专为 NPU 优化，移除了 Detect 层的解码与 Permute 操作
├── runs/
│   └── train/exp/weights/           # [产物] 存放 best.pt (最优权重)
├── train.py                         # [入口] 🚀 模型训练脚本
├── export_onnx.py                   # [导出] ★ 将 .pt 转为通用 .onnx (需确保调用 yolo_onnx.py)
├── detect.py                        # [测试] PC 端推理验证脚本
└── requirements.txt                 # [环境] 项目依赖包列表
```

------

## 4. 瑞芯微 SDK 仓库 (`rknn-toolkit2`)

> **定位**：官方资源库，提供环境安装包和底层文档支持。

Plaintext

```
rknn-toolkit2/
├── doc/                             # [文档] ★ 遇到报错时的权威参考
│   ├── 05_RKNN_Compiler_...pdf      # 算子支持列表 (排查 ONNX 算子不兼容问题)
│   └── RKNN_User_Guide_...pdf       # 用户指南
├── packages/                        # [安装包] Python API 安装文件 (.whl)
│   ├── x86_64/                      # ★ PC 端转换环境安装包 (WSL2 使用)
│   └── arm64/                       # 板端 Python 推理环境安装包
└── rknpu2/                          # [运行时]
    └── runtime/                     # 存放 librknnrt.so (C++ 部署需推送到板端 /usr/lib)
```

------

## 5. 根目录资源说明

| **文件/目录**               | **说明**                                                 |
| --------------------------- | -------------------------------------------------------- |
| **`install_conda_env.sh`**  | 环境初始化脚本，用于快速配置 Conda 环境。                |
| **`yolo_wsl.yaml`**         | Conda 环境配置文件，包含了转换所需的 python 版本及依赖。 |
| **`10_【北京迅为】...pdf`** | Hi3516 开发板官方 NPU 测试手册，包含环境搭建参考。       |
| **`CANN/`**                 | 华为 Ascend 工具链安装包存放目录。                       |
| **`\*.md`**                 | 项目配套的三份核心操作说明书（训练、OM转换、RKNN转换）。 |

------

**文档修订记录：**

- *2026-02-01*: 基于最新的文件树结构重构。修正了 RKNN 转换脚本的位置描述（明确其位于 `yolo5-edge-build/script/` 下），并详细列出了 `script` 目录下的可视化与格式转换工具。