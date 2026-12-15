import Foundation
import SwiftUI

enum KTColor {
    private static func shade(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat(hex >> 16) / 255, green: CGFloat((hex >> 8) & 255) / 255,
                           blue: CGFloat(hex & 255) / 255, alpha: 1)
        })
    }
    static let background = shade(0xF6F5EF, 0x0C151F)
    static let surface = shade(0xFDFDF9, 0x162330)
    static let accent = shade(0x086859, 0x72E4C4)
    static let gold = shade(0x96510E, 0xFAC579)
    static let night = shade(0x5067A0, 0x94ABE8)
    static let line = shade(0xDFE3DF, 0x263644)
}

enum ClockZone: String, CaseIterable, Identifiable {
    case beijing = "Asia/Shanghai", newYork = "America/New_York", london = "Europe/London"
    case dubai = "Asia/Dubai", tokyo = "Asia/Tokyo", hongKong = "Asia/Hong_Kong"
    case utc = "UTC", local = "device"
    var id: String { rawValue }
    var zone: TimeZone { TimeZone(identifier: rawValue) ?? .autoupdatingCurrent }
    func title(_ zh: Bool) -> String {
        switch self {
        case .beijing: return zh ? "北京" : "Beijing"
        case .newYork: return zh ? "纽约" : "New York"
        case .london: return zh ? "伦敦" : "London"
        case .dubai: return zh ? "迪拜" : "Dubai"
        case .tokyo: return zh ? "东京" : "Tokyo"
        case .hongKong: return zh ? "香港" : "Hong Kong"
        case .utc: return "UTC"
        case .local: return zh ? "设备" : "Device"
        }
    }
}

enum ClockText {
    static func parts(_ date: Date, _ zone: TimeZone) -> DateComponents {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone
        return cal.dateComponents([.year, .month, .day, .weekday, .hour, .minute, .second], from: date)
    }
    static func hm(_ date: Date, _ zone: TimeZone) -> String {
        let c = parts(date, zone)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }
    static func offset(_ date: Date, _ zone: TimeZone) -> String {
        let m = zone.secondsFromGMT(for: date) / 60
        return "UTC" + (m < 0 ? "−" : "+") + String(abs(m) / 60) +
            (m % 60 == 0 ? "" : String(format: ":%02d", abs(m) % 60))
    }
    static func day(_ date: Date, _ zone: TimeZone, _ zh: Bool) -> String {
        let c = parts(date, zone)
        let weekday = (zh ? ["周日","周一","周二","周三","周四","周五","周六"]
                      : ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"])[(c.weekday ?? 1) - 1]
        return String(format: "%02d/%02d", c.month ?? 0, c.day ?? 0) + "  " + weekday
    }
    static func remaining(_ seconds: Double) -> String {
        let total = max(0, Int(ceil(seconds)))
        return String(format: "%02d:%02d:%02d", total / 3600, total % 3600 / 60, total % 60)
    }
}

struct MarketLine: Identifiable {
    let market: Market
    let status: MarketSnapshot
    let spans: [TradingSpan]
    var id: String { market.id }

    func title(_ zh: Bool) -> String { zh ? market.zh : market.en }
    func state(_ zh: Bool) -> String {
        switch status.state {
        case .holiday: return zh ? "假日" : "Holiday"
        case .weekend: return zh ? "周末" : "Weekend"
        case .closed: return zh ? "休市" : "Closed"
        case .breakTime: return zh ? "间休" : "Break"
        case .open: return zh ? "交易中" : "Open"
        case .unknown:
            if status.isShortDay { return zh ? "半日市 · 时间待核" : "Half day · Hours pending" }
            return zh ? "待核实" : "Unknown"
        }
    }
    func action(_ zh: Bool) -> String {
        if status.state == .open {
            if let end = status.nextChange, let next = status.nextOpen,
               MarketClock.localDateKey(end, zone: market.zone) == MarketClock.localDateKey(next, zone: market.zone),
               next.timeIntervalSince(end) <= 3 * 3600 {
                if market.group == .stocks { return zh ? "午休" : "Lunch" }
                if market.group == .digital { return zh ? "维护" : "Pause" }
                return zh ? "暂停" : "Break"
            }
            return zh ? "收盘" : "Close"
        }
        return status.state == .breakTime ? (zh ? "复市" : "Resume") : (zh ? "开盘" : "Open")
    }
    func next(_ zone: TimeZone, _ day: DateInterval, _ zh: Bool) -> String {
        guard let next = status.nextChange else { return market.isContinuous ? "24/7" : "—" }
        let c = ClockText.parts(next, zone)
        let stamp = next >= day.end ? String(format: "%02d/%02d ", c.month ?? 0, c.day ?? 0) : ""
        return action(zh) + " " + stamp + ClockText.hm(next, zone)
    }
}

struct Board {
    let date: Date
    let day: DateInterval
    let zone: TimeZone
    let lines: [MarketLine]
    init(date: Date, zone: TimeZone) {
        self.zone = zone
        self.date = date
        let interval = MarketClock.dayWindow(containing: date, zone: zone)
        day = interval
        lines = Market.all.map { item in
            MarketLine(market: item, status: MarketClock.snapshot(item, at: date),
                       spans: MarketClock.spans(item, from: interval.start.addingTimeInterval(item.id == "NYSE" ? -14400 : 0),
                                                to: interval.end.addingTimeInterval(item.id == "NYSE" ? 19800 : 0)))
        }
    }
    var selectedFraction: CGFloat { max(0, min(1, date.timeIntervalSince(day.start) / day.duration)) }
    var active: Int { lines.filter { $0.status.state == .open && $0.status.isVerified }.count }
    var approximate: Int { lines.filter { $0.status.state == .open && $0.status.isVerified == false }.count }
}

struct Brand: View {
    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                VStack(alignment: .leading, spacing: 3) {
                    Capsule().frame(width: 15, height: 3)
                    Capsule().frame(width: 17, height: 3).offset(x: 6)
                    Capsule().frame(width: 12, height: 3).offset(x: 2)
                }.foregroundStyle(KTColor.accent)
                Rectangle().fill(KTColor.gold).frame(width: 2, height: 22)
            }
            Text("K TIMELINE").tracking(1.4).font(.system(size: 14, weight: .bold, design: .rounded))
        }
    }
}

struct ZoneClock: View {
    let board: Board
    let live: Bool
    let zh: Bool
    let edit: () -> Void
    let reset: () -> Void
    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Button(action: edit) {
                VStack(alignment: .leading, spacing: 3) {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        let tick = live ? context.date : board.date
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text(ClockText.hm(tick, board.zone))
                                .font(.system(size: 44, weight: .medium, design: .rounded))
                            Text(String(format: ":%02d", ClockText.parts(tick, board.zone).second ?? 0))
                                .font(.system(size: 25, weight: .medium, design: .rounded))
                                .foregroundStyle(live ? KTColor.accent : KTColor.gold)
                        }.monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
                    }
                    HStack(spacing: 6) {
                        Text(ClockText.day(board.date, board.zone, zh))
                        Text(ClockText.offset(board.date, board.zone))
                        Image(systemName: "calendar")
                    }.font(.caption.weight(.medium)).foregroundStyle(.secondary)
                        .lineLimit(1).minimumScaleFactor(0.78)
                }
            }.buttonStyle(.plain).accessibilityIdentifier("clock.edit")
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 5) {
                Button(action: reset) {
                    Label(live ? (zh ? "实时" : "Live") : (zh ? "回到现在" : "Go live"),
                          systemImage: live ? "dot.radiowaves.left.and.right" : "arrow.counterclockwise")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(live ? KTColor.accent : KTColor.gold)
                }.accessibilityIdentifier("clock.live")
                Text(zh ? "\(board.active + board.approximate) 开市 · 含 \(board.approximate) 个估算" :
                        "\(board.active + board.approximate) open (\(board.approximate) est.)")
                    .font(.caption.weight(.medium)).foregroundStyle(.secondary)
                    .minimumScaleFactor(0.7).lineLimit(1)
            }
        }
    }
}
