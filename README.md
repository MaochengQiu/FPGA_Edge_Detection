# V11-G3 双目标与斜视矩形实验版

当前入口是 [START_HERE_G3.md](START_HERE_G3.md)，固件为 `programming/ti60f225_oob_V11_G3.bit`，M7 显示 `G3 N:`。最终构建、测试、资源、时序与哈希见 `reports/g3_release_manifest.json`；没有上板验收结论。

## 下文为历史 G1 参考，不是本目录当前交付状态

当前固件 programming/ti60f225_oob_V11_G1.bit，屏幕标识EGR。工程入口ti60f225_oob.xml。原v11-gray-baseline与bit不变。切到M7显示正常彩色视频及CIRCLE/SQUARE/RECT/NONE。

默认M3/T50/PRE2，M0～M6保持。中央ROI内放一个大而完整、背景干净的目标，矩形/方形接近水平垂直。识别结果约滞后一帧，定位8像素量化。禁止把离线结果当作实板通过。

使用/算法/同步/限制：docs/V11_G1.md。
实际测试、修改清单、资源和时序：reports/V11_G1_VALIDATION.md。
机器校验清单：reports/g1_release_manifest.json。
编译：scripts/build_g1.ps1；验证入口见说明。旧START_HERE及旧报告为历史，不作为G1新结果。
# 本目录已更新为 V11-G3

请先看 [START_HERE_G3.md](START_HERE_G3.md)。这是双目标与斜视矩形实验工程；下面保留的视频系统原说明不代表本轮识别能力和验收状态。最终证据见 reports/g3_release_manifest.json。

