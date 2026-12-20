# 版本管理

当前可烧录正式交付是 V11-G3，见根目录 README 及 START_HERE_G3.md。

旧版本不是独立的当前工程。保留历史文档、仿真参考模块、测试数据和构建证据，用来解释技术演进与回归验证。

- `reference/g2_firmware/`：历史 G2 bit/hex，仅作回归比较，**不是当前烧录文件**。
- `reports/g2_release_manifest.json`：原 G2 发布清单，保留发布时路径与哈希；旧固件已归档到上述 reference 目录。
- `docs/history/start-here/`：早期 E 系列、G1/G1R/G2 的入口文档，仅供参考。
- `docs/history/UPLOAD_MANIFEST_G2.json`：历史打包清单，不作为当前发布指引。
- `scripts/publish_g3.py` 当前对照仓库内历史 G2 清单及参考固件，不依赖外部的旧工程树。更早期的 finalize/publish 脚本作为历史过程保留，不能用于当前 G3 发布。

原始 G3 验证记录和固件保持字节不变。可执行 `python scripts/verify_g3_release.py` 对照原始发布清单核验当前编译输入及固件。
