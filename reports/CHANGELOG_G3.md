# G2 → G3 修改清单

只修改三个 RTL 源文件，工程 XML、引脚、约束及其他 RTL 由发布脚本对 G2 的已发布哈希逐项校验。

| 文件 | 改动 |
|---|---|
| rtl/edge/geometry/img_geometry.sv | 最多两个有效结果、重复候选抑制、四角点/四条边的倾斜模型验证、同步 RAM 支持图、双缓冲曲线 profile、部分完成结果的安全帧提交 |
| rtl/edge/geometry/img_geometry_overlay.sv | 双目标 HUD、沿实际四边形而非轴向框着色、绿色实测边缘与琥珀拟合虚线、同步 profile 的曲线着色；不再以中心十字为主要标记 |
| rtl/edge/top/img_pipeline.sv | 接入第二组结果、四角点和逐行 profile；沿用同周期 final_edge/final_token，原 composer 输入时序不变 |

新增 `sim/tb_g3_raster.sv`、`tb_g3_rgb.sv`、`tb_g3_overlay.sv`、`tb_g3_faults.sv`，新增 G3 测试/构建/发布脚本、测试卡和说明。G2 原测试框架仍作为回归使用，不用旧版本 PASS 冒充本轮验证。

资源优化方式：移除未使用的 best_queue；把原先复制到寄存器、通过宽组合选择器读取的逐行轮廓，改为两个目标各自的双缓冲同步 RAM；四边支持图也用同步 RAM 并顺序清零。运算器仍顺序复用，没有复制两套视频或分类流水线。

G3 不包含 PCB 检测、通用旋转椭圆、多目标跟踪、任意角度全画面识别或物理尺寸标定。四边形模型在既定矩形测试场景下标为 RECT，不等同于证明实物的三维直角性质。
