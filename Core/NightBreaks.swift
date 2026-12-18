import Foundation

/// Exchange dates are the evenings on which no new night session begins.
/// Prior overnight tails still belong to the previous session. See CALENDARS.md.
struct NightBreak: Identifiable, Sendable {
    struct Notice: Sendable {
        let eve: String
        let zh: String
        let en: String
    }

    static let notices = [
        Notice(eve: "2026-12-31", zh: "元旦", en: "New Year"),
        Notice(eve: "2027-02-04", zh: "春节", en: "Spring Festival"),
        Notice(eve: "2027-04-02", zh: "清明节", en: "Qingming"),
        Notice(eve: "2027-04-30", zh: "劳动节", en: "Labour Day"),
        Notice(eve: "2027-06-08", zh: "端午节", en: "Dragon Boat"),
        Notice(eve: "2027-09-14", zh: "中秋节", en: "Mid-Autumn"),
        Notice(eve: "2027-09-30", zh: "国庆节", en: "National Day")
    ]

    static let contracts: Set<String> = ["SHFE", "INE", "DCE", "CZCE"]
    static let eves = Set(notices.map(\.eve))
    let notice: Notice
    var id: String { notice.eve }
    let close: Date
    let reopen: Date
    let night: Date

    /// Derive the three bells from the contract's real segments, including
    /// intraday pauses. A missing boundary must never become a guessed time.
    static func schedule(for market: Market) -> [NightBreak] {
        guard contracts.contains(market.id) else { return [] }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = market.zone
        return notices.compactMap { notice in
            let parts = notice.eve.split(separator: "-").compactMap { Int($0) }
            guard parts.count == 3,
                  let start = cal.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])),
                  let end = cal.date(byAdding: .day, value: 1, to: start),
                  let last = MarketClock.spans(market, from: start, to: end).last,
                  last.isVerified, last.end < end else { return nil }
            let next = MarketClock.snapshot(market, at: last.end)
            guard next.isVerified, let reopen = next.nextOpen, reopen >= end else { return nil }
            let window = MarketClock.dayWindow(containing: reopen, zone: market.zone)
            let spans = MarketClock.spans(market, from: window.start, to: window.end)
            guard let night = spans.last, night.isVerified,
                  cal.component(.hour, from: night.start) >= 18 else { return nil }
            return NightBreak(notice: notice, close: last.end, reopen: reopen, night: night.start)
        }
    }

    // Only show the shared hours if every listed contract agrees on all bells.
    static let common: [NightBreak] = {
        let schedules = Market.all.filter { contracts.contains($0.id) }.map { schedule(for: $0) }
        guard schedules.count == contracts.count, let first = schedules.first else { return [] }
        return first.filter { row in
            schedules.allSatisfy { rows in
                rows.contains { $0.id == row.id && $0.close == row.close &&
                    $0.reopen == row.reopen && $0.night == row.night }
            }
        }
    }()
}
