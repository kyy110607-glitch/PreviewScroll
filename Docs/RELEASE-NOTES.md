# PreviewScroll 0.1.0-beta.6

**Test build for macOS.** PreviewScroll adds distance to fast flicks in Apple Preview while keeping small movements precise. It leaves system scrolling settings alone.

- The multiplier ranges from 1× (pause) to 12× in 0.1× steps. The default is 4×. Keep your existing setting when upgrading.
- The guide explains which app to add in each picker and checks access. It cannot tell whether a grant expires tomorrow.
- Beta 6 updates setup, documentation, feedback and packaging. The reader and acceleration curve are unchanged from Beta 5.
- For the local test package, choose `PreviewScroll-0.1.0-beta.6-universal.zip`. It is ad-hoc signed and has **no Apple notarization**. Gatekeeper may reject it. If you cannot verify its origin, stop. Developers can review and build the source. Use `SHA256SUMS.txt` to check the download.
- Build target macOS 13+, arm64 and x86_64. Older systems and Intel hardware need more testing. On supported systems grant control of Preview alone. Some layouts may select a sidebar. If scrolling feels wrong, choose 1× or quit.

See [installation and permissions](../README.md), [known test gaps](../TESTING.md) and [reporting guidelines](../SECURITY.md).

## 中文说明

适用于 macOS「预览」的 PDF 滚动加速工具。轻滑精读，快滑翻页。默认 4×，范围 1×–12×。Beta 6 改进权限引导和发布流程，沿用 Beta 5 的滚动曲线。

本地测试包为 `PreviewScroll-0.1.0-beta.6-universal.zip`，临时签名，未经 Apple 公证，系统可能阻止启动。请先确认来源和校验值。旧系统和 Intel 真机仍待验证。支持按应用授权时只选择苹果「预览」。部分布局可能选中侧栏，遇到问题可切到 1× 或退出。

请查看[安装和权限图解](../README.zh-CN.md)。欢迎反馈系统版本、芯片、输入设备、倍率和复现步骤，请勿附私人文稿。
