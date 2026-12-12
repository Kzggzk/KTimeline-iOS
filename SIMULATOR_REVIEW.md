# K Timeline 1.0.0 · 模拟器验收记录

[源代码](https://github.com/Kzggzk/KTimeline-iOS/tree/27d69a407c46b5f7a2cd41fef02cb4b20b4423b7) · [云端测试](https://github.com/Kzggzk/KTimeline-iOS/actions/runs/49015020846) · [下载 28 张原图](https://github.com/Kzggzk/KTimeline-iOS/actions/runs/49015020846/artifacts/16634642000)

iPhone 17 Pro 模拟器运行 iOS 26.2，构建环境为 macos-15 和 Xcode 26.3。218 项单元测试、4 项界面测试均通过。验收范围限于该模拟器和本轮截图所覆盖的界面。实体 iPhone、签名归档、Apple 处理和上架状态均需另行核实。

本轮按 7 个界面分别核对简体中文、英文及深浅两种主题。截图中大号时间处于预览模式，固定在北京时间 2026 年 12 月 14 日 10:00。顶部状态栏显示模拟器时间。列表在视口边缘可继续滚动。

| 界面 | 复查结果 |
| --- | --- |
| 市场总览 | 预览时刻和刻度对齐。纽约日期为前一日，估算数单列。 |
| 美股详情 | 纽约 09:30 与北京 22:30 配对，预览倒计时为 12 小时 30 分钟。|
| 加密 | 全天条带连续，期货维护时间单列。 |
| 期货 | 夜盘时段与估算符号可见。 |
| 自选 | 星标可见，英文单数显示正确。 |
| 日程 | 暂停和午休分别标注，倒计时按列对齐。 |
| 外汇 | 预计活跃时段及跨日日期可读。 |

未发现空白页面、固定控件相互覆盖或完整可见行内文字被截断。本次截图展示按设备时钟和内置日历计算的排期。≈ 表示仍需核对的节假日或合约安排，临时停市无法通过截图核实。

## Verification record

- Source commit `27d69a407c46b5f7a2cd41fef02cb4b20b4423b7`
- Verification run `49015020846`, attempt `1`
- Review artifact `kt-review-49015020846-1`
- Manifest SHA-256 `f86448e87f2c4b3c6ba4c5575df98337f4c770255d21d020ffc17507f954fe52`

The GitHub artifact requires sign-in and is scheduled to expire on 2026-12-19 at 19:30 UTC. If the artifact expires, the source changes or CI runs again, verify the new run and inspect all new captures before signing. This record grants no credentials or release authorization.
