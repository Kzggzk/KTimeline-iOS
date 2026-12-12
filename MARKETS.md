# K Timeline 市场时段与来源

核对日期为 2026-12-12。共 38 行，含 19 行股票、4 行数字资产和 15 行商品期货。代码是应用内部标识，例如 `BZ` 指向 ICE 布伦特合约 B。`PAR` 和 `NYSE` 各自合并两家核心交易时间一致的市场。每个期货市场选用明确的代表合约，其他合约可能不同。

默认周一至周五，开市时刻计入，收市时刻不计入。时间使用交易所时区和系统时区数据库。点表中代码可查交易所或交易平台资料。节假日、半日市、临时开市和年历覆盖范围见 [交易日历](CALENDARS.md)。尚未收录年历的市场按常规时段估算。当前时段表不用于历史行情回测，无法感知临时停牌或系统维护。

## 股票

| 代码与来源 | 市场或合约 | 所用时区 | 当地常规时段 | 范围 |
| --- | --- | --- | --- | --- |
| [NYSE](https://www.nyse.com/trade/hours-calendars) | 美国股市 | `America/New_York` | 09:30–16:00 | 纽约证交所与纳斯达克股票常规时段，不含盘前盘后。 |
| [TSX](https://www.tsx.com/en/trading/calendars-and-trading-hours/trading-hours) | 多伦多 | `America/Toronto` | 09:30–16:00 | 多交所股票连续交易，不含延长交易。 |
| [B3](https://www.b3.com.br/en_us/solutions/platforms/puma-trading-system/for-members-and-traders/trading-hours/equities/) | 圣保罗 | `America/Sao_Paulo` | 10:00–17:55，美国夏令时为 10:00–16:55 | 股票连续交易。美国夏令时期间提前一小时结束，不含收市竞价。 |
| [LSE](https://www.londonstockexchange.com/en/resources/faqs/personal-investing) | 伦敦 | `Europe/London` | 08:00–16:30 | 伦交所主板股票，不含收市竞价及延时交易。 |
| [PAR](https://www.euronext.com/en/trading/trading-hours-holidays) | 巴黎与阿姆斯特丹 | `Europe/Paris` | 09:00–17:30 | 泛欧巴黎与阿姆斯特丹股票连续交易，不含收市竞价。 |
| [XETRA](https://www.cashmarket.deutsche-boerse.com/cash-en/trading/trading-calendar-and-trading-hours) | 法兰克福 | `Europe/Berlin` | 09:00–17:30 | Xetra 核心时段，不含零售延时交易。 |
| [SIX](https://www.six-group.com/dam/download/sites/education/preparatory-documentation/trading-module/trading-on-ssx-trading-module-en.pdf) | 苏黎世 | `Europe/Zurich` | 09:00–17:20 | 瑞士股票连续交易止于 17:20，不含收市竞价及盘后交易。 |
| [JSE](https://www.jse.co.za/sites/default/files/media/documents/2020-02/Volume%20200%20-%20Guide%20to%20Testing%20Services%20v1.00.pdf) | 约翰内斯堡 | `Africa/Johannesburg` | 09:00–16:50 | 南非股票连续交易，16:50 起收市竞价另计。 |
| [DFM](https://www.dfm.ae/investing/services/how-to-trade) | 迪拜 | `Asia/Dubai` | 10:00–14:45 | 迪拜金融市场连续交易，不含 14:45 起的收市阶段。 |
| [TADAWUL](https://www.saudiexchange.sa/wps/portal/saudiexchange/rules-guidance/capital-market-overview/trading-cycle-and-times/) | 沙特 | `Asia/Riyadh` | 周日至周四 10:00–15:00 | 沙特股票周日至周四交易，开收盘竞价另计。 |
| [NSE](https://www.nseindia.com/static/market-data/market-timings) | 孟买 | `Asia/Kolkata` | 09:15–15:30 | 印度 NSE 普通股票，采用非 CAS 时段，不含 T+0 品种。 |
| [SSE](https://english.sse.com.cn/start/trading/schedule/) | 上海 | `Asia/Shanghai` | 09:30–11:30、13:00–15:00 | 沪市 A 股，含 14:57 起的收盘集合竞价。 |
| [SZSE](https://www.szse.cn/English/services/trading/tradOverview/) | 深圳 | `Asia/Shanghai` | 09:30–11:30、13:00–15:00 | 深市 A 股，含 14:57 起的收盘集合竞价。 |
| [HKEX](https://www.hkex.com.hk/Services/Trading-hours-and-Severe-Weather-Arrangements/Trading-Hours/Securities-Market?sc_lang=en) | 香港 | `Asia/Hong_Kong` | 09:30–12:00、13:00–16:00 | 港股上午与下午时段，不含延续早市和收市竞价。 |
| [SGX](https://www.sgx.com/securities/trading) | 新加坡 | `Asia/Singapore` | 09:00–12:00、13:00–17:00 | 新加坡股票的两个常规时段，收市流程另计。 |
| [TSE](https://www.jpx.co.jp/english/equities/trading/domestic/01.html) | 东京 | `Asia/Tokyo` | 09:00–11:30、12:30–15:30 | 东京国内股票，下午时段含收市竞价。 |
| [KRX](https://global.krx.co.kr/contents/GLB/01/0109/0109000000/guide_to_trading_in_the_korean_stock_market.pdf) | 首尔 | `Asia/Seoul` | 09:00–15:30 | 韩国 KRX 股票常规时段，含收市竞价，不含其他交易平台。 |
| [ASX](https://www.asx.com.au/markets/market-resources/trading-hours-calendar/cash-market-trading-hours) | 悉尼 | `Australia/Sydney` | 10:00–16:00 | 澳洲股票开盘有秒级随机偏移，按 10:00 整分显示。 |
| [NZX](https://www.nzx.com/learning/issuer-participant-resources/nzx-trading/anatomy-of-a-trading-day) | 新西兰 | `Pacific/Auckland` | 10:00–16:45 | 新西兰股票连续交易，不含 16:45 起的收市阶段。 |

## 数字资产

| 代码与来源 | 市场或合约 | 所用时区 | 当地常规时段 | 范围 |
| --- | --- | --- | --- | --- |
| [BTC](https://www.binance.com/en/square/post/22786259876978) | 比特币 | `Etc/UTC` | 每日 00:00–24:00 | 比特币现货通常全天交易，单个平台可能维护。 |
| [ETH](https://www.okx.com/en-gb/help/cryptocurrency-trading-app-web) | 以太坊 | `Etc/UTC` | 每日 00:00–24:00 | 以太币现货通常全天交易，平台维护另计。 |
| [SPOT](https://www.coinbase.com/advanced-markets) | 加密现货 | `Etc/UTC` | 每日 00:00–24:00 | Binance、Coinbase、OKX 常规现货，不含单一交易对维护或地区限制。 |
| [CMECRYPTO](https://www.cmegroup.com/markets/cryptocurrencies/bitcoin/bitcoin/specs) | CME 加密 | `America/Chicago` | 每日开放，周一至周五 16:00–16:02 及周六 02:00–04:00 暂停 | 以 CME 比特币期货为例。芝加哥周一至周五 16:00–16:02、周六 02:00–04:00 维护。 |

## 商品期货

| 代码与来源 | 市场或合约 | 所用时区 | 当地常规时段 | 范围 |
| --- | --- | --- | --- | --- |
| [GC](https://www.cmegroup.com/markets/metals/precious/gold/specs) | COMEX 黄金 | `America/Chicago` | 前日 17:00–16:00 | COMEX 黄金期货 GC，芝加哥前一日 17:00 开始，交割月另计。 |
| [SI](https://www.cmegroup.com/markets/metals/precious/silver/specs) | COMEX 白银 | `America/Chicago` | 前日 17:00–16:00 | COMEX 白银期货 SI，芝加哥 16:00–17:00 为例行间歇。 |
| [HG](https://www.cmegroup.com/markets/metals/base/copper/specs) | COMEX 铜 | `America/Chicago` | 前日 17:00–16:00 | COMEX 铜期货 HG，按 Globex 电子盘，不含场外申报。 |
| [CL](https://www.cmegroup.com/markets/energy/crude-oil/light-sweet-crude.contractSpecs.html) | WTI 原油 | `America/Chicago` | 前日 17:00–16:00 | NYMEX 轻质低硫原油期货 CL，采用芝加哥时间。 |
| [NG](https://www.cmegroup.com/markets/energy/natural-gas/natural-gas.contractSpecs.html) | 天然气 | `America/Chicago` | 前日 17:00–16:00 | NYMEX 亨利港天然气期货 NG，交割月到期例外另计。 |
| [BZ](https://www.ice.com/products/219/Brent-Crude-Futures) | 布伦特原油 | `Europe/London` | 周日 23:00 至周一 23:00，周二至周五 01:00–23:00，换时周见下文 | ICE 布伦特期货 B，周日晚开周一盘。英美换时不同步时按伦敦时间提前一小时。 |
| [GRAINS](https://www.cmegroup.com/markets/agriculture/grains/corn/specs) | CBOT 谷物 | `America/Chicago` | 前日 19:00–07:45、08:30–13:20 | 以 CBOT 玉米期货 ZC 为例，芝加哥 07:45–08:30 暂停交易。 |
| [LME](https://www.lme.com/trading/trading-venues/trading-times) | 伦敦金属 | `Europe/London` | 01:00–19:00 | 以 LME 铜为例，按 LMEselect 电子盘，不含场内圈内交易。 |
| [SHFE](https://www.shfe.com.cn/services/calenderandholidays/tradinghours/) | 上期所 | `Asia/Shanghai` | 09:00–10:15、10:30–11:30、13:30–15:00、21:00–次日 02:30 | 以上期所黄金 AU 为例，夜盘至次日 02:30，周五夜盘延续至周六。 |
| [DCE](https://www.dce.com.cn/) | 大商所 | `Asia/Shanghai` | 09:00–10:15、10:30–11:30、13:30–15:00、21:00–23:00 | 以大商所铁矿石 I 为例，上午休息 15 分钟，夜盘至 23:00。 |
| [CZCE](https://www.czce.com.cn/cn/content_file/flfg/zcjywgz/pzxz/2026/11/a97e74ce10cf4e92a51c2e5a4da697a3.pdf) | 郑商所 | `Asia/Shanghai` | 09:00–10:15、10:30–11:30、13:30–15:00、21:00–23:00 | 以郑商所白糖 SR 为例，夜盘 21:00–23:00。 |
| [INE](https://www.ine.cn/services/calenderandholidays/tradinghours/) | 上海能源 | `Asia/Shanghai` | 09:00–10:15、10:30–11:30、13:30–15:00、21:00–次日 02:30 | 以能源中心原油 SC 为例，夜盘从当晚 21:00 持续至次日 02:30。 |
| [DGCX](https://www.dgcx.ae/trading/overview) | 迪拜商品 | `Asia/Dubai` | 04:00–23:55 | 以迪拜黄金期货 DG 为例，最后交易日可能提前结束。 |
| [MCX](https://www.mcxindia.com/faq/market-operations) | 印度商品 | `Asia/Kolkata` | 09:00–23:55，美国夏令时为 09:00–23:30 | 以 MCX 黄金为例。美国夏令时期间于印度时间 23:30 收盘，其余为 23:55。 |
| [TOCOM](https://www.jpx.co.jp/english/derivatives/products/energy/platts-dubai-futures/01.html) | 东京商品 | `Asia/Tokyo` | 08:45–15:45、17:00–次日 06:00 | 以东京商品交易所普氏迪拜原油期货为例，夜盘至次日 06:00，节假日可另行开市。 |

## 核对跨日、换时与维护窗口

- **两家美国交易所**。另参照 [Nasdaq](https://www.nasdaq.com/market-activity/stock-market-holiday-schedule) 的常规时段。美股延长交易、其他市场不同标的的盘后或零售交易不纳入核心时钟。
- **巴西 B3**。按 [3 月 9 日时刻表，附件 3](https://www.b3.com.br/data/files/E3/B2/C2/12/BC09C910F37907C9AC094EA8/OC%20005-2026%20PRE%20NOVOS%20HORARIOS%20DE%20NEGOCIACAO_PT.pdf#page=8) 和 [11 月 3 日时刻表，附件 2](https://www.b3.com.br/data/files/83/36/BB/10/4F881A10F75B881AAC094EA8/CL%20055-2026-VNC%20NOVOS%20HORARIOS%20DE%20NEGOCIACAO_EN.pdf#page=6) 取收市竞价开始时刻。两种收市时间按纽约夏令时切换，遇休市顺延至下一个交易日。
- **欧洲股票**。[Euronext 现金市场流程示意](https://www.euronext.com/en/media/5724/download#page=10) 用于核对巴黎和阿姆斯特丹的连续交易段。SIX 和 JSE 也采用连续交易结束时刻，详见表中交易所资料第 31 页与第 9 页。
- **现货与加密期货**。现货代表通常可交易的时段，跨 UTC 午夜不产生额外开收市。CME 的 [新安排于 2026 年 5 月 29 日生效](https://www.cmegroup.com/media-room/press-releases/2026/6/01/cme-group-announceslaunchof247cryptocurrencyfuturesandoptionstra)，按 Globex Bitcoin 期货计，另见 [维护公告](https://www.cmegroup.com/trading-hours)。周日全天无常规维护。早于新安排的日期按原周日至周五时段估算。BTIC、TAS 和 ClearPort 各有不同窗口。
- **美国商品期货**。交易日用收盘日标识。周一合约在周日开盘，周五收盘后不会在周五晚重新开盘。[WTI 时段](https://www.cmegroup.com/education/courses/introduction-to-crude-oil/product-overview/wti-overview) 和 [天然气时段](https://www.cmegroup.com/education/courses/introduction-to-natural-gas/nat-gas-product-overview) 均换算为芝加哥当地时间。CBOT 日盘按玉米期货，排除 TAS。
- **ICE 布伦特**。按现行合约规格，周日 23:00 伦敦时间开市。美国已采用夏令时而英国仍为标准时间时，英美时差为四小时。依照 [ICE 2026 临时安排](https://www.ice.com/publicdocs/futures/Trading_Schedule_Temporary_Trading_Hours_for_DST.pdf#page=2)，周日 22:00 至周一 22:00，周二至周五 00:00–22:00。过渡周以外恢复表中时间。后续年份按相同换时逻辑估算。
- **中国和日本商品夜盘**。图上按开始交易的自然日排列，因此周五夜盘可延伸到周六凌晨，周日不会凭空出现一段夜盘。结算交易日归属以交易所为准。大商所代码链接到交易所首页，日夜盘具体时刻参考 [中银国际期货转载的铁矿石合约及注 3](https://bocifco.com.cn/newsinfo.aspx?cid=4&id=42076) 和 [交易时间段](https://bocifco.com.cn/newsinfo.aspx?cid=3&id=16389)。郑商所另见 [既有白糖合约细则第八条](https://www.czce.com.cn/cn/uploadfile/2022/08/31/20220831173953727.pdf#page=1)。
- **印度 MCX**。使用国际定价非农产品的交易窗口。美国进入夏令时后，印度黄金收市提前 25 分钟。节日半日市须另查 [MCX 节假日安排](https://www.mcxindia.com/market-operations/trading-surveillance/trading-holidays)。
