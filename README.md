# 看见边界 · FPGA 实时视觉系统

**Real-time FPGA Edge Detection & Dual-Object Contour Recognition**

基于 Efinix Titanium Ti60F225 的嵌入式视觉系统，在 FPGA 上完成摄像头采集、预处理、边缘提取、几何轮廓识别与 HDMI 显示。系统支持灰度与二值边缘实时分屏，已在 PCB、文字和网格图案上验证边缘输出，并实现圆形与矩形同屏识别。

<p align="center">
  <img src="assets/demo/product-front.jpg" alt="模块化 FPGA 视觉整机" width="48%">
  <img src="assets/demo/dual-target-g3.jpg" alt="V11-G3 上板实拍：圆形与矩形双目标识别" width="48%">
</p>

<p align="center"><b>1080p @ 60 Hz HDMI 输出</b> · 每拍一像素流水线 · 8 种显示模式 · 最多 2 个分离目标</p>

## PCBA 应用 · 芯片贴装角度检测

<img src="assets/demo/chip-angle.webp" alt="贴装角度检测模拟画面，绿色标出芯片引脚与焊盘，白色虚线表示水平基准，红框圈出模拟旋转 16° 的芯片" width="900">

*应用模拟画面。绿色标出引脚和焊盘轮廓，白色虚线表示板面参考方向，红框与 `error: 16°` 标出预设的偏转案例。图中的 16° 为模拟输入。*

这项应用以固定板型和指定芯片位号为起点。已有的 FPGA 像素流水线负责提取封装、引脚和焊盘的候选边缘，贴装角度检测方案在这些边缘上增加板级定位、局部拟合和容差判定。

1. **建立焊盘基准**。从板上定位点估计板面的坐标变换，将采集图像对齐到参考板。用 CAD 或空板参考图确定目标焊盘组，对同一排焊盘的中心做直线拟合，得到基准方向 `θ_pad`。
2. **拟合芯片方向**。只在该器件的局部区域内筛选边缘点，对与焊盘排对应的封装长边或引脚排列方向做稳健直线拟合，得到 `θ_chip`。两路方向都在同一校正平面内计算，直线方向用 `atan2(v_y, v_x)` 表示。
3. **计算偏角并判定**。用 `Δθ = ((θ_chip − θ_pad + 90°) mod 180°) − 90°` 计算两条直线的最小有符号夹角。采用图像坐标约定，顺时针为正。边缘点与拟合质量满足要求时，将 `|Δθ|` 与该位号的贴装角度容差比较。超限时标红并显示偏角，遮挡或置信度不足时提交复核。对称封装还需要用引脚排对应关系或 Pin 1 标记确认方向。

**验证状态**　V11-G3 已上板验证 PCB 二值边缘输出和圆形、矩形双目标识别。上图展示的是拟扩展的贴装角度检测流程，当前固件尚无贴装角度测量的上板验证或精度数据。

## 上板实拍

摄像头采集文字、网格和 PCB 图案，FPGA 完成实时边缘计算并输出至 HDMI。

| 同一场景分屏对照 | 密集 PCB 轮廓提取 |
| :---: | :---: |
| <img src="assets/demo/pcb-split.jpg" alt="PCB 灰度与二值边缘分屏" width="440"> | <img src="assets/demo/pcb-edge.jpg" alt="PCB 图案二值边缘" width="440"> |
| 左侧灰度原图，右侧实时边缘 | 呈现走线、焊盘、板框和器件轮廓 |
| <img src="assets/demo/text-split.jpg" alt="文字场景分屏实拍" width="440"> | <img src="assets/demo/grid-edge.jpg" alt="网格边缘显示实拍" width="440"> |
| 文字与界面结构 | 规则线条、交点及边界 |

### 双目标识别与可解释轮廓

<img src="assets/demo/dual-target-g3.jpg" alt="G3 N:2 A:CIRCLE B:RECT 实拍" width="680">

最终 G3 固件的现场 HUD 显示 `G3 N:2 A:CIRCLE B:RECT`，圆形与矩形同屏识别。画面中的绿色轮廓表示与已验证模型相符的实测边缘；在允许的局部缺口处，算法可用琥珀色虚线表达拟合补线，避免混淆真实观测和模型预测。

## 项目亮点

- **端到端硬件视觉链路**：SC431HAI MIPI CSI 摄像头 → Bayer 重建 → DDR3 三缓冲 → 自研图像流水线 → HDMI 输出；按键可直接调节，不依赖主机推理。
- **高质量边缘提取**：灰度化、四档预处理、Sobel 梯度、非极大值抑制（NMS）与局部双阈值连接，兼顾轮廓细节与噪声抑制。
- **独立几何识别支路**：边缘经 4×4 OR 汇聚后进行有界候选搜索、轴向圆/椭圆与四边形验证；识别结果在帧边界提交，主视频流水线不被阻塞。
- **交互可观察**：灰度/边缘同屏、彩色红边叠加、梯度预览、双目标 HUD、阈值实时调节、冻结及链路诊断。
- **软硬件协同整机**：可拆装防护框架与手动双自由度摄像头云台，便于取景、调试和展示。

<p align="center">
  <img src="assets/demo/product-angle.jpg" alt="整机斜视图" width="48%">
  <img src="assets/demo/camera-mount.jpg" alt="摄像头俯仰与方位调节结构" width="48%">
</p>

## 系统架构

<img src="assets/diagrams/system-architecture.png" alt="摄像头、DDR3 帧缓存、FPGA 处理及 HDMI 数据路径" width="900">

数字图像处理核心位于 [`rtl/edge/`](rtl/edge/)。主链路使用流式行缓存与固定流水线，对齐 RGB、边缘与视频同步信号；几何支路采用共享分类器、同步 RAM、双缓冲轮廓和增量直线绘制，在有限 FPGA 资源下实现最多两个目标的结果提交。

<img src="assets/diagrams/pixel-pipeline.png" alt="像素处理流水线" width="900">

<details>
<summary>识别支路：从候选提取、形状验证到双缓冲发布</summary>

<img src="assets/diagrams/geometry-pipeline.png" alt="几何识别流水线" width="900">

<img src="assets/diagrams/frame-sync.png" alt="结果双缓冲与帧边界同步" width="900">

</details>

## 性能与验证

| 指标 | V11-G3 最终版本 |
| :--- | :--- |
| 图像有效分辨率 | 1920 × 1080 |
| HDMI 输出刷新率 / 像素时钟 | 60 Hz / 148.5 MHz |
| 摄像头新帧更新 | 现场 HUD 约 30 帧/s（非独立仪器测量） |
| 主图像处理核 | II = 1；流水线填满后每有效时钟处理 1 个像素 |
| 主核固定流水延迟 | 13,261 拍，约 89.3 μs（不含曝光、DDR、显示器等） |
| 几何识别 | 中央 960 × 540 ROI；最多两个分离目标；4 像素级量化；约 1 个显示帧滞后 |
| XLR / 片上 RAM / DSP | 45,960 / 60,800（75.59%）；211 / 256（82.42%）；42 / 160（26.25%） |
| 静态时序 | 最小 setup/hold 均 +0.026 ns；HDMI 像素域 setup +0.610 ns |

### 已验证的范围

* **上板现象**：G3 圆与矩形双目标同屏识别；文字、网格、PCB 样图等边缘输出实拍。
* **RTL 验证**：84 帧直接边缘/历史能力回归（含 8 帧完整 HD），另有 8 帧 RGB 全链路集成、叠加、异常恢复及原视频回归。
* **工程构建**：历史 Efinity 2026.1 最终记录中 map、interface、pnr、pgm 全部 PASS；固件与源码由 SHA-256 清单绑定。

圆/方形/矩形、轴向椭圆及一定倾斜/透视下的矩形候选有对应离线测试覆盖。当前并不是通用多目标跟踪、物理尺寸测量或 PCB 缺陷检测系统；目标须在中心 ROI 内完整、分离，斜视矩形是应用假设下的候选标签。

证据：[最终验证记录](reports/V11_G3_VALIDATION.md) · [发布清单](reports/g3_release_manifest.json) · [上板实拍补充记录](docs/BOARD_DEMO.md)

## 上板体验

1. 使用 Ti60F225 开发板、SC431HAI MIPI CSI 摄像头及 HDMI 显示器，连接供电和视频接口。
2. 在 Efinity Programmer 中选择 [V11-G3 固件](programming/ti60f225_oob_V11_G3.bit)（另有 [HEX](programming/ti60f225_oob_V11_G3.hex)）；不要烧录中间构建文件或历史参考固件。
3. 系统默认 **M3 / T=50 / PRE2**。短按 KEY3 切换模式，KEY1/KEY2 调大/调小阈值，长按 KEY3 切换预处理档位；KEY1 + KEY2 冻结/恢复。
4. 进入 M7，确认几何 HUD 为 `G3 N:`，将两个轮廓清楚、互不交叠的目标放入中央 ROI。

| 模式 | 显示内容 | 模式 | 显示内容 |
| :--- | :--- | :--- | :--- |
| M0 | 彩色原图 | M4 | 彩色图 + 红色边缘叠加 |
| M1 | 灰度图 | M5 | 梯度幅值灰度图 |
| M2 | 黑底白线二值边缘 | M6 | 白平衡与视频链路诊断 |
| M3 | 左灰度、右边缘分屏 | M7 | 几何分类与轮廓 HUD |

完整使用条件、构建与测试入口见 [START_HERE_G3.md](START_HERE_G3.md)。若只需校验正式源码与固件身份，可执行 `python scripts/verify_g3_release.py`。

## 仓库结构

| 路径 | 内容 |
| :--- | :--- |
| [`rtl/`](rtl/) | 视频链路、边缘处理与几何 RTL |
| [`ti60f225_oob.xml`](ti60f225_oob.xml) | Efinity 工程入口（配套 SDC、PERI 与 IP） |
| [`programming/`](programming/) | 最终 G3 bit/hex 固件 |
| [`scripts/`](scripts/) · [`sim/`](sim/) | 构建、回归测试与仿真激励 |
| [`test_cards/`](test_cards/) | 规则几何测试卡 |
| [`reports/`](reports/) | 构建、时序、资源及验证证据 |
| [`assets/`](assets/) | 上板实拍、架构图及展示海报 |
| [`reference/`](reference/) · [`docs/`](docs/) | 历史回归参考、技术说明和使用文档 |

当前正式工程为 **V11-G3**；[历史参考与回归数据](docs/HISTORY.md) 服务于可复现性，不是并列的交付版本。

[查看作品展示海报](assets/poster.png)（海报的工业应用区域为概念示意，不代表额外上板测试）。

第三方板级 IP 与参考设计的原有版权和许可声明保留，详见 [NOTICE.txt](NOTICE.txt)。
