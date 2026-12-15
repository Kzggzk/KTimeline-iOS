import Foundation

enum MarketGroup: String, CaseIterable, Sendable {
    case stocks, digital, futures
}

struct Market: Identifiable, Hashable, Sendable {
    let id: String
    let zh: String
    let en: String
    let zone: TimeZone
    let sessions: [Session]
    let weekdays: Set<Int>
    let group: MarketGroup
    let url: String
    let noteZH: String
    let noteEN: String

    var isContinuous: Bool {
        id == "BTC" || id == "ETH" || id == "SPOT"
    }

    private static let newYork = TimeZone(identifier: "America/New_York") ?? .gmt
    // The first Chicago civil day with weekend trading began on May 29, 2026.
    private static let cryptoLaunch = Date(timeIntervalSince1970: 1_780_030_800)

    /// Resolve weekly rules before the exchange's holiday overrides. Weekdays
    /// follow Gregorian Calendar numbering (Sunday is 1). Date is local midnight.
    func sessions(on date: Date, day weekday: Int) -> [Session] {
        guard weekdays.contains(weekday) else { return [] }
        switch id {
        case "CMECRYPTO":
            if date < Self.cryptoLaunch {
                switch weekday {
                case 1: return [Session(1020, 1440)]
                case 6: return [Session(0, 960)]
                case 7: return []
                default: return [Session(0, 960), Session(1020, 1440)]
                }
            }
            switch weekday {
            case 1: return [Session(0, 1440)]
            case 7: return [Session(0, 120), Session(240, 1440)]
            default: return sessions
            }
        case "B3":
            return Self.newYork.isDaylightSavingTime(for: date) ? [Session(600, 1015)] : sessions
        case "MCX":
            return Self.newYork.isDaylightSavingTime(for: date) ? [Session(540, 1410)] : sessions
        case "BZ":
            // ICE opens two hours earlier on Sunday. Both bounds follow the
            // U.S. clock during the weeks the U.S. and U.K. change separately.
            let difference = zone.secondsFromGMT(for: date) - Self.newYork.secondsFromGMT(for: date)
            let adjustment = difference / 60 - 300
            let opening = weekday == 2 ? -60 : 60
            return [Session(opening + adjustment, 1380 + adjustment)]
        default:
            return sessions
        }
    }

    // The catalog stores local civil minutes. Sessions extending past 1440
    // start on this day and end the next morning. See MARKETS.md for scope.
    static let all: [Market] = [
        // STOCKS
        Market(
            id: "NYSE", zh: "美国股市", en: "NYSE & Nasdaq",
            zone: TimeZone(identifier: "America/New_York") ?? .gmt,
            sessions: [Session(570, 960)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.nyse.com/trade/hours-calendars",
            noteZH: "美股核心时段采用纽交所日历，不含盘前盘后及期权。",
            noteEN: "Core equities follow the NYSE calendar. Excludes extended hours and options."
        ),
        Market(
            id: "TSX", zh: "多伦多", en: "Toronto",
            zone: TimeZone(identifier: "America/Toronto") ?? .gmt,
            sessions: [Session(570, 960)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.tsx.com/en/trading/calendars-and-trading-hours/trading-hours",
            noteZH: "多交所股票连续交易，不含延长交易。",
            noteEN: "TSX equities in continuous trading. Extended trading excluded."
        ),
        Market(
            id: "B3", zh: "圣保罗", en: "São Paulo",
            zone: TimeZone(identifier: "America/Sao_Paulo") ?? .gmt,
            sessions: [Session(600, 1075)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.b3.com.br/en_us/solutions/platforms/puma-trading-system/for-members-and-traders/trading-hours/equities/",
            noteZH: "股票连续交易。美国夏令时期间提前一小时结束，不含收市竞价。",
            noteEN: "Cash equities. Continuous trading ends an hour earlier during U.S. daylight time."
        ),
        Market(
            id: "LSE", zh: "伦敦", en: "London",
            zone: TimeZone(identifier: "Europe/London") ?? .gmt,
            sessions: [Session(480, 990)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.londonstockexchange.com/en/resources/faqs/personal-investing",
            noteZH: "伦交所主板股票，不含收市竞价及延时交易。",
            noteEN: "LSE main market equities. Closing auction and extended hours excluded."
        ),
        Market(
            id: "PAR", zh: "巴黎与阿姆斯特丹", en: "Paris & Amsterdam",
            zone: TimeZone(identifier: "Europe/Paris") ?? .gmt,
            sessions: [Session(540, 1050)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.euronext.com/en/trading/trading-hours-holidays",
            noteZH: "泛欧巴黎与阿姆斯特丹股票连续交易，不含收市竞价。",
            noteEN: "Euronext Paris and Amsterdam equities in continuous trading only."
        ),
        Market(
            id: "XETRA", zh: "法兰克福", en: "Frankfurt",
            zone: TimeZone(identifier: "Europe/Berlin") ?? .gmt,
            sessions: [Session(540, 1050)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.cashmarket.deutsche-boerse.com/cash-en/trading/trading-calendar-and-trading-hours",
            noteZH: "Xetra 核心时段，不含零售延时交易。",
            noteEN: "Xetra core session. Extended retail trading excluded."
        ),
        Market(
            id: "SIX", zh: "苏黎世", en: "Zurich",
            zone: TimeZone(identifier: "Europe/Zurich") ?? .gmt,
            sessions: [Session(540, 1040)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.six-group.com/dam/download/sites/education/preparatory-documentation/trading-module/trading-on-ssx-trading-module-en.pdf",
            noteZH: "瑞士股票连续交易止于 17:20，不含收市竞价及盘后交易。",
            noteEN: "Swiss equities until the 17:20 closing auction. Trade at last excluded."
        ),
        Market(
            id: "JSE", zh: "约翰内斯堡", en: "Johannesburg",
            zone: TimeZone(identifier: "Africa/Johannesburg") ?? .gmt,
            sessions: [Session(540, 1010)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.jse.co.za/sites/default/files/media/documents/2020-02/Volume%20200%20-%20Guide%20to%20Testing%20Services%20v1.00.pdf",
            noteZH: "南非股票连续交易，16:50 起收市竞价另计。",
            noteEN: "JSE equities in continuous trading. The 16:50 closing auction is excluded."
        ),
        Market(
            id: "DFM", zh: "迪拜", en: "Dubai",
            zone: TimeZone(identifier: "Asia/Dubai") ?? .gmt,
            sessions: [Session(600, 885)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.dfm.ae/investing/services/how-to-trade",
            noteZH: "迪拜金融市场连续交易，不含 14:45 起的收市阶段。",
            noteEN: "DFM regular trading until pre-close starts at 14:45."
        ),
        Market(
            id: "TADAWUL", zh: "沙特", en: "Saudi Arabia",
            zone: TimeZone(identifier: "Asia/Riyadh") ?? .gmt,
            sessions: [Session(600, 900)],
            weekdays: Set(1...5), group: .stocks,
            url: "https://www.saudiexchange.sa/wps/portal/saudiexchange/rules-guidance/capital-market-overview/trading-cycle-and-times/",
            noteZH: "沙特股票周日至周四交易，开收盘竞价另计。",
            noteEN: "Saudi equities trade Sunday through Thursday. Auctions excluded."
        ),
        Market(
            id: "NSE", zh: "孟买", en: "Mumbai",
            zone: TimeZone(identifier: "Asia/Kolkata") ?? .gmt,
            sessions: [Session(555, 930)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.nseindia.com/static/market-data/market-timings",
            noteZH: "印度 NSE 普通股票，采用非 CAS 时段，不含 T+0 品种。",
            noteEN: "NSE cash equities on the non-CAS timetable. T+0 shares excluded."
        ),
        Market(
            id: "SSE", zh: "上海", en: "Shanghai",
            zone: TimeZone(identifier: "Asia/Shanghai") ?? .gmt,
            sessions: [Session(570, 690), Session(780, 900)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://english.sse.com.cn/start/trading/schedule/",
            noteZH: "沪市 A 股，含 14:57 起的收盘集合竞价。",
            noteEN: "Shanghai A shares, including the 14:57 closing auction."
        ),
        Market(
            id: "SZSE", zh: "深圳", en: "Shenzhen",
            zone: TimeZone(identifier: "Asia/Shanghai") ?? .gmt,
            sessions: [Session(570, 690), Session(780, 900)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.szse.cn/English/services/trading/tradOverview/",
            noteZH: "深市 A 股，含 14:57 起的收盘集合竞价。",
            noteEN: "Shenzhen A shares, including the 14:57 closing auction."
        ),
        Market(
            id: "HKEX", zh: "香港", en: "Hong Kong",
            zone: TimeZone(identifier: "Asia/Hong_Kong") ?? .gmt,
            sessions: [Session(570, 720), Session(780, 960)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.hkex.com.hk/Services/Trading-hours-and-Severe-Weather-Arrangements/Trading-Hours/Securities-Market?sc_lang=en",
            noteZH: "港股上午与下午时段，不含延续早市和收市竞价。",
            noteEN: "Hong Kong equities. Extended morning and closing auction excluded."
        ),
        Market(
            id: "SGX", zh: "新加坡", en: "Singapore",
            zone: TimeZone(identifier: "Asia/Singapore") ?? .gmt,
            sessions: [Session(540, 720), Session(780, 1020)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.sgx.com/securities/trading",
            noteZH: "新加坡股票的两个常规时段，收市流程另计。",
            noteEN: "SGX securities in the morning and afternoon sessions, before pre-close."
        ),
        Market(
            id: "TSE", zh: "东京", en: "Tokyo",
            zone: TimeZone(identifier: "Asia/Tokyo") ?? .gmt,
            sessions: [Session(540, 690), Session(750, 930)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.jpx.co.jp/english/equities/trading/domestic/01.html",
            noteZH: "东京国内股票，下午时段含收市竞价。",
            noteEN: "Tokyo domestic equities, including the afternoon closing auction."
        ),
        Market(
            id: "KRX", zh: "首尔", en: "Seoul",
            zone: TimeZone(identifier: "Asia/Seoul") ?? .gmt,
            sessions: [Session(540, 930)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://global.krx.co.kr/contents/GLB/01/0109/0109000000/guide_to_trading_in_the_korean_stock_market.pdf",
            noteZH: "韩国 KRX 股票常规时段，含收市竞价，不含其他交易平台。",
            noteEN: "KRX regular equities session including the closing auction. Other venues excluded."
        ),
        Market(
            id: "ASX", zh: "悉尼", en: "Sydney",
            zone: TimeZone(identifier: "Australia/Sydney") ?? .gmt,
            sessions: [Session(600, 960)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.asx.com.au/markets/market-resources/trading-hours-calendar/cash-market-trading-hours",
            noteZH: "澳洲股票开盘有秒级随机偏移，按 10:00 整分显示。",
            noteEN: "ASX cash equities. Randomised opening is shown at 10:00 to minute precision."
        ),
        Market(
            id: "NZX", zh: "新西兰", en: "New Zealand",
            zone: TimeZone(identifier: "Pacific/Auckland") ?? .gmt,
            sessions: [Session(600, 1005)],
            weekdays: Set(2...6), group: .stocks,
            url: "https://www.nzx.com/learning/issuer-participant-resources/nzx-trading/anatomy-of-a-trading-day",
            noteZH: "新西兰股票连续交易，不含 16:45 起的收市阶段。",
            noteEN: "NZX equities in normal trading until pre-close starts at 16:45."
        ),
        // DIGITAL
        Market(
            id: "BTC", zh: "比特币", en: "Bitcoin",
            zone: TimeZone(identifier: "Etc/UTC") ?? .gmt,
            sessions: [Session(0, 1440)],
            weekdays: Set(1...7), group: .digital,
            url: "https://www.binance.com/en/square/post/22786259876978",
            noteZH: "比特币现货通常全天交易，单个平台可能维护。",
            noteEN: "Bitcoin spot generally trades around the clock. Venue outages can occur."
        ),
        Market(
            id: "ETH", zh: "以太坊", en: "Ether",
            zone: TimeZone(identifier: "Etc/UTC") ?? .gmt,
            sessions: [Session(0, 1440)],
            weekdays: Set(1...7), group: .digital,
            url: "https://www.okx.com/en-gb/help/cryptocurrency-trading-app-web",
            noteZH: "以太币现货通常全天交易，平台维护另计。",
            noteEN: "Ether spot generally trades around the clock. Maintenance varies by venue."
        ),
        Market(
            id: "SPOT", zh: "加密现货", en: "Crypto spot",
            zone: TimeZone(identifier: "Etc/UTC") ?? .gmt,
            sessions: [Session(0, 1440)],
            weekdays: Set(1...7), group: .digital,
            url: "https://www.coinbase.com/advanced-markets",
            noteZH: "Binance、Coinbase、OKX 常规现货，不含单一交易对维护或地区限制。",
            noteEN: "Binance, Coinbase and OKX spot markets. Pair outages and regional restrictions vary."
        ),
        Market(
            id: "CMECRYPTO", zh: "CME 加密", en: "CME Crypto",
            zone: TimeZone(identifier: "America/Chicago") ?? .gmt,
            sessions: [Session(0, 960), Session(962, 1440)],
            weekdays: Set(1...7), group: .digital,
            url: "https://www.cmegroup.com/markets/cryptocurrencies/bitcoin/bitcoin/specs",
            noteZH: "以 CME 比特币期货为例。芝加哥周一至周五 16:00–16:02、周六 02:00–04:00 维护。",
            noteEN: "CME Bitcoin futures. Chicago maintenance runs 16:00–16:02 weekdays and 02:00–04:00 Saturday."
        ),
        // FUTURES
        Market(
            id: "GC", zh: "COMEX 黄金", en: "Gold",
            zone: TimeZone(identifier: "America/Chicago") ?? .gmt,
            sessions: [Session(-420, 960)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.cmegroup.com/markets/metals/precious/gold/specs",
            noteZH: "COMEX 黄金期货 GC，芝加哥前一日 17:00 开始，交割月另计。",
            noteEN: "COMEX Gold futures GC start at 17:00 the prior day. Expiry exceptions excluded."
        ),
        Market(
            id: "SI", zh: "COMEX 白银", en: "Silver",
            zone: TimeZone(identifier: "America/Chicago") ?? .gmt,
            sessions: [Session(-420, 960)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.cmegroup.com/markets/metals/precious/silver/specs",
            noteZH: "COMEX 白银期货 SI，芝加哥 16:00–17:00 为例行间歇。",
            noteEN: "COMEX Silver futures SI. Daily break from 16:00 to 17:00 Chicago time."
        ),
        Market(
            id: "HG", zh: "COMEX 铜", en: "Copper",
            zone: TimeZone(identifier: "America/Chicago") ?? .gmt,
            sessions: [Session(-420, 960)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.cmegroup.com/markets/metals/base/copper/specs",
            noteZH: "COMEX 铜期货 HG，按 Globex 电子盘，不含场外申报。",
            noteEN: "COMEX Copper futures HG on Globex. Off-exchange reporting excluded."
        ),
        Market(
            id: "CL", zh: "WTI 原油", en: "WTI Crude",
            zone: TimeZone(identifier: "America/Chicago") ?? .gmt,
            sessions: [Session(-420, 960)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.cmegroup.com/markets/energy/crude-oil/light-sweet-crude.contractSpecs.html",
            noteZH: "NYMEX 轻质低硫原油期货 CL，采用芝加哥时间。",
            noteEN: "NYMEX Light Sweet Crude Oil futures CL on Globex, in Chicago time."
        ),
        Market(
            id: "NG", zh: "天然气", en: "Natural Gas",
            zone: TimeZone(identifier: "America/Chicago") ?? .gmt,
            sessions: [Session(-420, 960)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.cmegroup.com/markets/energy/natural-gas/natural-gas.contractSpecs.html",
            noteZH: "NYMEX 亨利港天然气期货 NG，交割月到期例外另计。",
            noteEN: "NYMEX Henry Hub Natural Gas futures NG. Expiry exceptions excluded."
        ),
        Market(
            id: "BZ", zh: "布伦特原油", en: "Brent Crude",
            zone: TimeZone(identifier: "Europe/London") ?? .gmt,
            sessions: [Session(60, 1380)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.ice.com/products/219/Brent-Crude-Futures",
            noteZH: "ICE 布伦特期货 B，周日晚开周一盘。英美换时不同步时按伦敦时间提前一小时。",
            noteEN: "ICE Brent futures B open Sunday night. London hours move one hour earlier when U.S. and U.K. clocks diverge."
        ),
        Market(
            id: "GRAINS", zh: "CBOT 谷物", en: "CBOT Grains",
            zone: TimeZone(identifier: "America/Chicago") ?? .gmt,
            sessions: [Session(-300, 465), Session(510, 800)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.cmegroup.com/markets/agriculture/grains/corn/specs",
            noteZH: "以 CBOT 玉米期货 ZC 为例，芝加哥 07:45–08:30 暂停交易。",
            noteEN: "CBOT Corn futures ZC represent grains. Chicago trading pauses from 07:45 to 08:30."
        ),
        Market(
            id: "LME", zh: "伦敦金属", en: "London Metals",
            zone: TimeZone(identifier: "Europe/London") ?? .gmt,
            sessions: [Session(60, 1140)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.lme.com/trading/trading-venues/trading-times",
            noteZH: "以 LME 铜为例，按 LMEselect 电子盘，不含场内圈内交易。",
            noteEN: "LME Copper futures on LMEselect. Ring and telephone trading excluded."
        ),
        Market(
            id: "SHFE", zh: "上期所", en: "Shanghai Futures",
            zone: TimeZone(identifier: "Asia/Shanghai") ?? .gmt,
            sessions: [Session(540, 615), Session(630, 690), Session(810, 900), Session(1260, 1590)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.shfe.com.cn/services/calenderandholidays/tradinghours/",
            noteZH: "以上期所黄金 AU 为例，夜盘至次日 02:30，周五夜盘延续至周六。",
            noteEN: "SHFE Gold AU. The 21:00 session ends at 02:30 next day, including Saturday morning."
        ),
        Market(
            id: "DCE", zh: "大商所", en: "Dalian",
            zone: TimeZone(identifier: "Asia/Shanghai") ?? .gmt,
            sessions: [Session(540, 615), Session(630, 690), Session(810, 900), Session(1260, 1380)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.dce.com.cn/",
            noteZH: "以大商所铁矿石 I 为例，上午休息 15 分钟，夜盘至 23:00。",
            noteEN: "DCE Iron Ore I. The morning break lasts 15 minutes. Evening trading ends at 23:00."
        ),
        Market(
            id: "CZCE", zh: "郑商所", en: "Zhengzhou",
            zone: TimeZone(identifier: "Asia/Shanghai") ?? .gmt,
            sessions: [Session(540, 615), Session(630, 690), Session(810, 900), Session(1260, 1380)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.czce.com.cn/cn/content_file/flfg/zcjywgz/pzxz/2026/11/a97e74ce10cf4e92a51c2e5a4da697a3.pdf",
            noteZH: "以郑商所白糖 SR 为例，夜盘 21:00–23:00。",
            noteEN: "CZCE White Sugar SR. The evening session runs from 21:00 to 23:00."
        ),
        Market(
            id: "INE", zh: "上海能源", en: "Shanghai Energy",
            zone: TimeZone(identifier: "Asia/Shanghai") ?? .gmt,
            sessions: [Session(540, 615), Session(630, 690), Session(810, 900), Session(1260, 1590)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.ine.cn/services/calenderandholidays/tradinghours/",
            noteZH: "以能源中心原油 SC 为例，夜盘从当晚 21:00 持续至次日 02:30。",
            noteEN: "INE Crude Oil SC. Night trading runs from 21:00 until 02:30 the following day."
        ),
        Market(
            id: "DGCX", zh: "迪拜商品", en: "Dubai Gold",
            zone: TimeZone(identifier: "Asia/Dubai") ?? .gmt,
            sessions: [Session(240, 1435)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.dgcx.ae/trading/overview",
            noteZH: "以迪拜黄金期货 DG 为例，最后交易日可能提前结束。",
            noteEN: "DGCX Gold futures DG. The last trading day can end earlier."
        ),
        Market(
            id: "MCX", zh: "印度商品", en: "India Gold",
            zone: TimeZone(identifier: "Asia/Kolkata") ?? .gmt,
            sessions: [Session(540, 1435)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.mcxindia.com/faq/market-operations",
            noteZH: "以 MCX 黄金为例。美国夏令时期间于印度时间 23:30 收盘，其余为 23:55。",
            noteEN: "MCX Gold futures close at 23:30 India time during U.S. daylight time and at 23:55 otherwise."
        ),
        Market(
            id: "TOCOM", zh: "东京商品", en: "Tokyo Commodities",
            zone: TimeZone(identifier: "Asia/Tokyo") ?? .gmt,
            sessions: [Session(525, 945), Session(1020, 1800)],
            weekdays: Set(2...6), group: .futures,
            url: "https://www.jpx.co.jp/english/derivatives/products/energy/platts-dubai-futures/01.html",
            noteZH: "以东京商品交易所普氏迪拜原油期货为例，夜盘至次日 06:00，节假日可另行开市。",
            noteEN: "TOCOM Platts Dubai Crude Oil futures. Night trading ends at 06:00 next day. Holiday trading varies."
        )
    ]
}
