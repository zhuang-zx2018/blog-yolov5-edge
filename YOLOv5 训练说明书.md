# YOLOv5 训练说明书

本文档旨在指导用户如何在本地环境中配置 YOLOv5，准备自定义数据集，并完成模型训练，最终获取可用于后续端侧部署（RKNN/OM）的 `.onnx` 权重文件。

> **参考文档**：
>
> - [YOLOv5 官方 Wiki](https://github.com/ultralytics/yolov5/wiki)
> - [训练自定义数据教程 (官方)](https://docs.ultralytics.com/yolov5/tutorials/train_custom_data)

------

## 1. 开发环境搭建

### 1.1 基础环境要求	

- **系统**: Windows (WSL2) / Ubuntu (推荐)
- **IDE**: PyCharm / VSCode
- **Python**: 3.10 (建议使用 Anaconda 管理环境)

![环境解释器](./文档图片/conda.png)

### 1.2 安装步骤

请按照以下步骤在 WSL2 中建立名为 `yolo_wsl` 的开发环境。

#### 1. 一键构建环境

本发布包已包含环境自动化安装脚本，可自动配置 Conda 环境及 RKNN 工具链依赖。请在终端执行：

```
# 赋予脚本执行权限
chmod +x install_conda_env.sh

# 运行安装脚本 (会自动创建名为 yolo_wsl 的环境)
./install_conda_env.sh
```

> **注意**：脚本运行期间请保持网络畅通。如果下载速度较慢，请确保已配置好终端代理。

#### 2. 激活环境

脚本运行完毕后，激活新创建的环境：

```
conda activate yolo_wsl
```

#### 3. 进入项目目录

环境激活后，即可进入训练目录开始工作：

```
cd yolo5-edge-train
```

> **提示**：核心依赖（如 PyTorch, OpenCV, RKNN-Toolkit2, Ultralytics）已通过脚本集成在环境中，通常**无需**再手动运行 `pip install -r requirements.txt`，直接运行项目代码即可。若提示缺少个别微小库，再根据提示补充安装。

------

## 2. 数据集准备

### 2.1 标注说明

- **工具**: 推荐使用 [LabelImg](https://github.com/heartexlabs/labelImg)。
- **格式**: 必须选择 **YOLO** 格式（生成 `.txt` 标签文件）。
- **规则**: `images`（图片）与 `labels`（标签）文件名必须一一对应。

### 2.2 目录结构

请将标注好的数据按照 **7:2:1**（训练:验证:测试）的比例放入 `data/myset` 目录下。 **注意：验证集目录名称为 `valid`。**

Plaintext

```
yolo5-edge-train/
└── data/
    └── myset/                  # 数据集根目录
        ├── images/             # 存放图片
        │   ├── train/          # 训练集
        │   ├── valid/          # 验证集
        │   └── test/           # 测试集
        └── labels/             # 存放 txt 标签 (结构同 images)
            ├── train/
            ├── valid/
            └── test/
```

### 2.3 修改配置文件

编辑 `yolo5-edge-train/data/data.yaml`，确保路径与类别名称正确：

YAML

```
# 1. 数据集路径配置
path: "data/myset"    # 数据集根目录 (相对于 train.py)
train: train/images   # 训练集图片
val: valid/images     # 验证集图片 (注意文件夹名为 valid)
test: test/images     # 测试集图片

# 2. 类别信息配置
nc: 3                 # 类别数量 (根据实际情况修改)
names: ['Clogs', 'Shoes', 'Socks']  # 标签名称 (顺序需与标注时的 classes.txt 一致)
```

------

## 3. 开始训练

### 3.1 命令行运行 (推荐)

使用命令行可以更直观地设置训练参数。在 `yolo5-edge-train` 目录下执行：

Bash

```
# 激活环境 (如果未激活)
conda activate yolo_wsl

# 启动训练
# --data: 指定数据配置文件
# --weights: 指定预训练权重 (端侧部署推荐 yolov5s.pt)
# --img: 输入图片尺寸 (默认640)
# --epochs: 训练轮数 (建议 100-300)
# --batch-size: 根据显存大小调整 (16 或 32)
python train.py --data data/data.yaml --weights yolov5s.pt --img 640 --epochs 100 --batch-size 16
```

### 3.2 PyCharm 右键运行

如果使用 PyCharm 开发：

1. 在项目树中找到 `train.py`。
2. 右键点击文件，选择 **Run 'train'**。
   - *注意：默认参数可能不符合需求，建议在 `Run/Debug Configurations` 中添加 Parameters（如 `--data data/data.yaml --epochs 100`）。*

![训练流程图](./文档图片/train.png)

------

## 4. 训练产物与模型获取

训练结束后，模型文件会保存在 `runs/train/exp` 目录下（如果多次运行，文件夹名为 `exp2`, `exp3` 递增）。

![训练产物](./文档图片/best_pt.png)

### 关键文件说明

- **`weights/best.pt`**: **[重要]** 验证集分数最高的模型权重。**这是后续进行模型转换（ONNX/RKNN/OM）的输入文件。**
- `weights/last.pt`: 训练结束时最后一轮的权重。
- `results.png`: 包含 Loss、mAP 等各项指标的训练曲线图。

------

## 5. 模型转换 (ONNX通用模型)

训练完成并得到满意的 `best.pt` 权重后，我们需要将其转换为通用的 ONNX 格式。这是后续转换为华为 OM 模型或瑞芯微 RKNN 模型的前置标准步骤。

### 5.1 导出前检查 (关键)

为了确保导出的模型适配边缘端 NPU（去除不必要的后处理算子），请务必检查导出脚本的引用：

1. 打开 `export_onnx.py`。

2. 检查文件头部的导入语句，确保使用的是修改版（三头输出）的 `yolo_onnx`：

   Python

   ```
   # 确保引用指向 yolo_onnx
   from models.yolo_onnx import ClassificationModel, Detect, DetectionModel, SegmentationModel
   ```

3. **！！！将best.pt放到与export_onnx同样一层目录下！！！**

![移动](./文档图片/move.png)

### 5.2 执行导出命令

请确保 `best.pt` 位于 `runs/train/exp/weights/` 目录下（或者将其复制到 `export_onnx.py` 同级目录并修改命令路径）。

在命令行中执行以下指令：

Bash

```
# 激活环境
conda activate yolo_wsl

# 导出 ONNX
# --weights: 权重文件路径
# --include onnx: 指定导出格式
# --opset 12: 指定算子集版本 (兼容性最佳)
# --simplify: 简化模型结构 (必须开启)
python export_onnx.py --weights best.pt --include onnx --opset 12 --simplify
```

> **参数说明**：
>
> - `--opset 12`: 目前主流 NPU 工具链（RKNN/CANN）对 Opset 12 的支持最为稳定。
> - `--simplify`: 依赖 `onnx-simplifier` 库，能去除胶水算子，这对后续模型转换成功率至关重要。

### 5.3 产物验证

命令执行成功后，将在权重文件同级目录下生成 `best.onnx`。建议使用 [Netron](https://netron.app/) 打开该文件进行快速检查：

- **输入**: `images` (1x3x640x640)
- **输出**: 应包含 **3个独立的输出节点**（对应不同尺度的特征图），而不是 1 个整合后的输出。

![产物验证](./文档图片/netron.png)

### 下一步操作

拿到 `best.pt` 后，请参考以下文档进行部署转换：

1. **华为昇腾部署**：请查阅 《yolo转换.om说明书.md》
2. **瑞芯微 RKNN 部署**：请查阅 《yolo转换.rknn说明书.md》