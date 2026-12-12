import Foundation
import SwiftUI
import WidgetKit

private struct ExchangeRow: Identifiable, Sendable {
    let id: String
    let state: MarketState
    let verified: Bool
    let boundary: Date?
    let localStamp: String
    let lunchFollows: Bool

    init(market: Market, at date: Date) {
        let snapshot = MarketClock.snapshot(market, at: date)
        id = market.id
        state = snapshot.state
        verified = snapshot.isVerified
        boundary = snapshot.nextChange
        if let change = snapshot.nextChange {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = market.zone
            let parts = calendar.dateComponents([.month, .day, .hour, .minute], from: change)
            localStamp = String(format: "%02d/%02d  %02d:%02d",
                                parts.month ?? 0, parts.day ?? 0, parts.hour ?? 0, parts.minute ?? 0)
            lunchFollows = snapshot.nextOpen.map { opening in
                opening > change && calendar.isDate(opening, inSameDayAs: change)
            } ?? false
        } else {
            localStamp = "—"
            lunchFollows = false
        }
    }

    func status(chinese: Bool) -> String {
        switch state {
        case .open: return chinese ? "交易中" : "Open"
        case .closed: return chinese ? "休市" : "Closed"
        case .holiday: return chinese ? "假日休市" : "Holiday"
        case .weekend: return chinese ? "周末休市" : "Weekend"
        case .breakTime: return chinese ? "午休" : "Lunch"
        case .unknown: return chinese ? "待核实" : "Unknown"
        }
    }

    func event(chinese: Bool) -> String {
        let prefix = verified ? "" : (chinese ? "预计" : "Est. ")
        guard case .some = boundary else { return chinese ? "待核实" : "Unknown" }
        switch state {
        case .open:
            if lunchFollows { return prefix + (chinese ? "午休" : "Break") }
            return prefix + (chinese ? "收盘" : "Close")
        case .breakTime: return prefix + (chinese ? "复市" : "Resume")
        case .closed, .holiday, .weekend: return prefix + (chinese ? "开盘" : "Open")
        case .unknown: return chinese ? "待核实" : "Unknown"
        }
    }
}

private struct MarketEntry: TimelineEntry, Sendable {
    let date: Date
    let rows: [ExchangeRow]
}

private struct MarketProvider: TimelineProvider {
    private var markets: [Market] {
        ["NYSE", "HKEX", "SSE"].compactMap { code in
            Market.all.first { $0.id == code }
        }
    }

    private func entry(at date: Date) -> MarketEntry {
        MarketEntry(date: date, rows: markets.map { ExchangeRow(market: $0, at: date) })
    }

    func placeholder(in context: Context) -> MarketEntry {
        entry(at: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (MarketEntry) -> Void) {
        completion(entry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<MarketEntry>) -> Void) {
        let now = Date()
        let horizon = now.addingTimeInterval(36 * 3600)
        var dates: Set<Date> = [now]
        for market in markets {
            // A new civil day can change the holiday label without opening the exchange.
            var midnight = MarketClock.dayWindow(containing: now, zone: market.zone).end
            while midnight > now && midnight < horizon {
                dates.insert(midnight)
                let following = MarketClock.dayWindow(containing: midnight, zone: market.zone).end
                guard following > midnight else { break }
                midnight = following
            }
            for span in MarketClock.spans(market, from: now, to: horizon) {
                if span.start > now { dates.insert(span.start) }
                if span.end < horizon { dates.insert(span.end) }
            }
        }
        // Keep a full extra day of entries in case WidgetKit defers the next refresh.
        let entries = dates.sorted().map { entry(at: $0) }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(12 * 3600))))
    }
}

private struct MarketBoard: View {
    let entry: MarketEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    @Environment(\.locale) private var locale

    private var chinese: Bool { locale.language.languageCode?.identifier == "zh" }
    private var dark: Bool { scheme == .dark }
    private var ink: Color { Color(red: 0.065, green: 0.105, blue: 0.135) }
    private var paper: Color { Color(red: 0.985, green: 0.968, blue: 0.925) }
    private var primary: Color { dark ? paper : ink }
    private var muted: Color { primary.opacity(0.72) }
    private var mint: Color {
        dark ? Color(red: 0.45, green: 0.93, blue: 0.75)
             : Color(red: 0.015, green: 0.405, blue: 0.295)
    }

    var body: some View {
        Group {
            if family == .systemSmall {
                VStack(spacing: 0) {
                    ForEach(entry.rows) { row in
                        compact(row)
                            .frame(maxHeight: .infinity)
                            .accessibilityElement(children: .combine)
                    }
                }
            } else {
                HStack(spacing: 8) {
                    ForEach(entry.rows) { row in
                        column(row)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityElement(children: .combine)
                    }
                }
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.72)
        .foregroundStyle(primary)
        .containerBackground(for: .widget) {
            dark ? ink : paper
        }
    }

    private func exchange(_ row: ExchangeRow) -> some View {
        HStack(spacing: 4) {
            Image(systemName: row.state == .open ? "circle.fill" : "circle")
                .font(.system(size: 6, weight: .bold))
                .foregroundStyle(row.state == .open ? mint : muted)
                .accessibilityHidden(true)
            Text(verbatim: row.id)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .accessibilityLabel(Text(verbatim: row.id + ", " + row.status(chinese: chinese)))
        }
    }

    @ViewBuilder
    private func countdown(_ row: ExchangeRow) -> some View {
        if let change = row.boundary, change > entry.date {
            // A bounded timer stops at zero if iOS delivers a later entry late.
            Text(timerInterval: entry.date...change, countsDown: true, showsHours: true)
                .monospacedDigit()
                .foregroundStyle(row.state == .open ? mint : primary)
        } else {
            Text(verbatim: "—")
        }
    }

    private func compact(_ row: ExchangeRow) -> some View {
        VStack(spacing: 1) {
            HStack(spacing: 3) {
                exchange(row).fixedSize()
                countdown(row)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            HStack(spacing: 2) {
                Text(verbatim: row.event(chinese: chinese))
                Spacer(minLength: 0)
                Text(verbatim: row.localStamp).monospacedDigit()
            }
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(muted)
        }
    }

    private func column(_ row: ExchangeRow) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            exchange(row)
            Text(verbatim: row.status(chinese: chinese))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(row.state == .open ? mint : muted)
                .accessibilityHidden(true)
            Spacer(minLength: 3)
            countdown(row)
                .font(.system(size: 19, weight: .semibold, design: .rounded))
            Rectangle()
                .fill(row.state == .open ? mint : muted.opacity(0.4))
                .frame(height: 1)
                .padding(.vertical, 3)
            Text(verbatim: row.event(chinese: chinese))
                .font(.system(size: 11, weight: .semibold))
            Text(verbatim: row.localStamp)
                .font(.system(size: 11, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(muted)
        }
    }
}

@main
struct MarketWidget: Widget {
    var body: some WidgetConfiguration {
        let chinese = Locale.current.language.languageCode?.identifier == "zh"
        return StaticConfiguration(kind: "KTimeline.Exchanges", provider: MarketProvider()) { entry in
            MarketBoard(entry: entry)
        }
        .configurationDisplayName(Text(verbatim: chinese ? "三地市场" : "Market clocks"))
        .description(Text(verbatim: chinese
            ? "纽约、香港和上海的交易倒计时。日期与时间为交易所当地时间。"
            : "Countdowns for New York, Hong Kong and Shanghai. Times and dates are local to each exchange."))
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
