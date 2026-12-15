import Foundation

/// A half-open interval of civil minutes relative to the exchange trading date.
/// For example, -360 means 18:00 on the prior day. 1440 is the following midnight.
struct Session: Sendable, Hashable {
    let start: Int
    let end: Int

    init(_ start: Int, _ end: Int) {
        self.start = start
        self.end = end
    }
}

enum MarketState: String, Sendable {
    case open, breakTime, closed, holiday, weekend, unknown
}

struct MarketSnapshot: Sendable {
    let state: MarketState
    let nextChange: Date?
    let nextOpen: Date?
    let nextClose: Date?
    let isVerified: Bool
    let isShortDay: Bool
}

struct TradingSpan: Sendable, Hashable {
    let start: Date
    let end: Date
    let isVerified: Bool

    fileprivate func contains(_ date: Date) -> Bool {
        start <= date && date < end
    }
}

enum MarketClock {
    private struct TradingDay {
        let sessions: [TradingSpan]
        let idle: MarketState
        let verified: Bool
        let shortened: Bool

        var hoursPending: Bool { shortened && idle == .unknown }

        func inBreak(at date: Date) -> Bool {
            guard let first = sessions.first, let last = sessions.last else { return false }
            return first.end <= date && date < last.start &&
                sessions.contains(where: { $0.contains(date) }) == false
        }
    }

    private static func calendar(_ zone: TimeZone) -> Calendar {
        var result = Calendar(identifier: .gregorian)
        result.timeZone = zone
        return result
    }

    static func dayWindow(containing date: Date, zone: TimeZone) -> DateInterval {
        window(date, in: calendar(zone))
    }

    private static func window(_ date: Date, in cal: Calendar) -> DateInterval {
        if let result = cal.dateInterval(of: .day, for: date) { return result }
        let start = cal.startOfDay(for: date)
        let end = cal.date(byAdding: .day, value: 1, to: start) ?? start
        return DateInterval(start: start, end: max(start, end))
    }

    static func localDateKey(_ date: Date, zone: TimeZone) -> String {
        dayKey(calendar(zone).dateComponents([.year, .month, .day], from: date))
    }

    private static func dayKey(_ parts: DateComponents) -> String {
        String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// Resolve each boundary in the exchange's own civil time. On a clock-change day,
    /// use the first occurrence of a repeated minute and advance gaps to the next valid time.
    private static func instant(_ minutes: Int, on day: DateInterval, in cal: Calendar) -> Date? {
        guard (-1440...2880).contains(minutes) else { return nil }
        if minutes == 0 { return day.start }
        if minutes == 1440 { return day.end }
        let offset = minutes < 0 ? -1 : minutes / 1440
        let within = minutes - offset * 1440
        let target: DateInterval
        if offset == 0 {
            target = day
        } else {
            guard let shifted = cal.date(byAdding: .day, value: offset, to: day.start) else { return nil }
            target = window(shifted, in: cal)
        }
        if target.duration == 86_400 {
            return target.start.addingTimeInterval(TimeInterval(within * 60))
        }
        guard let value = cal.date(
            bySettingHour: within / 60, minute: within % 60, second: 0,
            of: target.start, matchingPolicy: .nextTime,
            repeatedTimePolicy: .first, direction: .forward
        ), value >= target.start, value <= target.end else { return nil }
        return value
    }

    private static func schedule(_ market: Market, on day: DateInterval, in cal: Calendar) -> TradingDay {
        let parts = cal.dateComponents([.year, .month, .day, .weekday], from: day.start)
        let weekday = parts.weekday ?? 0
        let scheduled = market.weekdays.contains(weekday)
        let regular = market.sessions(on: day.start, day: weekday)
        let rule = MarketCalendar.rule(for: market, day: dayKey(parts))
        var hours: [Session] = scheduled ? regular : []
        // A venue's trading week can change over time, e.g. CME's weekend launch.
        var idle: MarketState = hours.isEmpty ? .weekend : .closed
        var verified = true
        var shortened = false
        switch rule {
        case .regular:
            break
        case .closed:
            hours = []
            idle = .holiday
        case .special(let special):
            hours = special
            idle = hours.isEmpty ? .holiday : .closed
            shortened = hours.isEmpty == false &&
                minutes(hours) < minutes(regular.isEmpty ? market.sessions : regular)
        case .shortDayPending:
            return TradingDay(sessions: [], idle: .unknown, verified: false, shortened: true)
        case .unverified:
            verified = false
        }
        var spans: [TradingSpan] = []
        for session in hours {
            guard let begin = instant(session.start, on: day, in: cal),
                  let end = instant(session.end, on: day, in: cal), begin < end else {
                verified = false
                continue
            }
            spans.append(TradingSpan(start: begin, end: end, isVerified: verified))
        }
        if hours.isEmpty == false && spans.isEmpty { idle = .unknown }
        return TradingDay(sessions: merged(spans), idle: idle,
                          verified: verified, shortened: shortened)
    }

    private static func minutes(_ sessions: [Session]) -> Int {
        sessions.reduce(0) { total, session in
            guard session.start >= -1440, session.end <= 2880, session.end > session.start else {
                return total
            }
            return total + session.end - session.start
        }
    }

    /// Adjacent sessions have no reopening. This is also important for 24-hour markets.
    private static func merged(_ spans: [TradingSpan]) -> [TradingSpan] {
        var result: [TradingSpan] = []
        for span in spans.sorted(by: { $0.start < $1.start }) {
            if let prior = result.last, prior.end >= span.start {
                result.removeLast()
                result.append(TradingSpan(start: prior.start, end: max(prior.end, span.end),
                                          isVerified: prior.isVerified && span.isVerified))
            } else {
                result.append(span)
            }
        }
        return result
    }

    /// Returns full, uncut exchange sessions intersecting [from, to). A trading
    /// date on either side can contribute to the visible day through overnight trading.
    static func spans(_ market: Market, from: Date, to: Date) -> [TradingSpan] {
        guard from < to else { return [] }
        let cal = calendar(market.zone)
        var day = window(from, in: cal)
        if let previous = cal.date(byAdding: .day, value: -1, to: day.start) {
            day = window(previous, in: cal)
        }
        var result: [TradingSpan] = []
        while day.start < day.end {
            let data = schedule(market, on: day, in: cal)
            result += data.sessions.filter { $0.start < to && $0.end > from }
            if day.start >= to { break }
            day = window(day.end, in: cal)
        }
        return result.sorted { $0.start < $1.start }
    }

    /// The next change is a real open or close, including lunch and reopening.
    /// Midnight by itself does not count. A missing boundary never means "close now".
    static func snapshot(_ market: Market, at date: Date) -> MarketSnapshot {
        let cal = calendar(market.zone)
        let today = window(date, in: cal)
        let local = schedule(market, on: today, in: cal)
        if local.hoursPending {
            return MarketSnapshot(state: .unknown, nextChange: nil, nextOpen: nil, nextClose: nil,
                                  isVerified: false, isShortDay: true)
        }
        if market.isContinuous, local.sessions.contains(where: { $0.contains(date) }) {
            // The reference spot schedule has no closing bell, including at midnight.
            return MarketSnapshot(state: .open, nextChange: nil, nextOpen: nil, nextClose: nil,
                                  isVerified: local.verified, isShortDay: false)
        }
        var nearby: [TradingDay] = [local]
        if let prior = cal.date(byAdding: .day, value: -1, to: today.start) {
            nearby.append(schedule(market, on: window(prior, in: cal), in: cal))
        }
        var day = window(today.end, in: cal)
        let tomorrow = schedule(market, on: day, in: cal)
        nearby.append(tomorrow)
        let active = nearby.first { item in item.sessions.contains { $0.contains(date) } }
        let pause = nearby.first { $0.inBreak(at: date) }
        let source = active ?? pause ?? local
        let state: MarketState
        if case .some = active {
            state = .open
        } else if case .some = pause {
            state = .breakTime
        } else {
            state = local.idle
        }

        var spans = merged(nearby.flatMap(\.sessions).filter { $0.end > date })
        // Inspect an additional day beyond a candidate close to account for
        // negative opening minutes. Do not invent a close at the search horizon.
        // Never skip a known short session to count down to a later regular one.
        var pending = tomorrow.hoursPending
        for _ in 0..<30 {
            if pending { break }
            if let following = spans.first(where: { $0.start > date }), following.end < day.start {
                break
            }
            guard day.end > day.start else { break }
            day = window(day.end, in: cal)
            let data = schedule(market, on: day, in: cal)
            pending = data.hoursPending
            spans = merged(spans + data.sessions)
        }
        let upcoming = spans.first { $0.start > date && $0.start < day.start }
        let closing = spans.first { $0.end > date && $0.end < day.start }
        let change = state == .open ? closing?.end : upcoming?.start
        let boundaryVerified = state == .open ? closing?.isVerified : upcoming?.isVerified
        return MarketSnapshot(state: state, nextChange: change, nextOpen: upcoming?.start,
                              nextClose: closing?.end, isVerified: source.verified && (boundaryVerified ?? (pending == false)),
                              isShortDay: source.shortened)
    }
}
