# K Timeline · 全球市场时钟

A native iPhone clock for 38 market rows, four regional FX windows and one shared timeline. Based on [K Timeline](https://k-timeline.netlify.app/).

Choose a display zone and drag the cursor to compare venues at one instant. The timeline uses the actual duration of the chosen civil day. The clock follows the device, including system clock changes. It does not independently synchronize with exchange servers.

交易时段按交易所当地时间计算。常规时段与估算时段分开标记，未核实的假期、临时停市和个别合约例外，以交易所公告为准。本应用不提供实时报价、下单或投资建议。

- iOS 17+, SwiftUI, Swift Charts and WidgetKit. Swift 5 language mode with complete concurrency checks.
- XcodeGen project definition in `project.yml`. See [BUILD.md](BUILD.md) for the verification and release gates.
- [Calendar coverage](CALENDARS.md) · [Market definitions](MARKETS.md) · [Privacy](PRIVACY.md) · [Support](https://github.com/Kzggzk/KTimeline-iOS/issues)
