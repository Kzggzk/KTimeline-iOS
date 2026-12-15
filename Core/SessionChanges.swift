import Foundation

/// A rolling window of exchange dates, including the selected local day.
/// Only cash equity schedules are day-based here. Futures need contract rules.
struct SessionChanges: Sendable {
    struct Entry: Identifiable, Sendable {
        enum Kind: Sendable {
            case shortDayPending
            case holiday(reopens: Date?)
            case special(opens: Date, closes: Date)
        }
        let id: String
        let kind: Kind
    }

    let entries: [Entry]
    let firstDay: String
    let lastDay: String
    let hasGaps: Bool

    init(market: Market, from moment: Date) {
        var day = MarketClock.dayWindow(containing: moment, zone: market.zone)
        firstDay = MarketClock.localDateKey(day.start, zone: market.zone)
        var last = firstDay
        var changes: [Entry] = []
        var gaps = false
        for _ in 0..<90 {
            guard day.end > day.start else { gaps = true; break }
            let key = MarketClock.localDateKey(day.start, zone: market.zone)
            last = key
            switch MarketCalendar.rule(for: market, day: key) {
            case .regular: break
            case .unverified: gaps = true
            case .shortDayPending:
                changes.append(Entry(id: key, kind: .shortDayPending))
            case .closed:
                let state = MarketClock.snapshot(market, at: day.start)
                let next = state.isVerified ? state.nextOpen : nil
                changes.append(Entry(id: key, kind: .holiday(reopens: next)))
            case .special:
                let spans = MarketClock.spans(market, from: day.start, to: day.end)
                if let first = spans.first, let final = spans.last,
                   first.isVerified, final.isVerified {
                    changes.append(Entry(id: key, kind: .special(opens: first.start, closes: final.end)))
                } else {
                    gaps = true
                }
            }
            day = MarketClock.dayWindow(containing: day.end, zone: market.zone)
        }
        entries = changes
        lastDay = last
        hasGaps = gaps
    }
}
