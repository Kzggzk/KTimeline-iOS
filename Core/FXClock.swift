import Foundation

enum FXCity: String, CaseIterable, Identifiable, Sendable {
    case sydney = "Australia/Sydney"
    case tokyo = "Asia/Tokyo"
    case london = "Europe/London"
    case newYork = "America/New_York"

    var id: String { rawValue }

    func name(_ zh: Bool) -> String {
        switch self {
        case .sydney: return zh ? "悉尼" : "Sydney"
        case .tokyo: return zh ? "东京" : "Tokyo"
        case .london: return zh ? "伦敦" : "London"
        case .newYork: return zh ? "纽约" : "New York"
        }
    }

    // Approximate nine-hour dealing desks, in each city's own civil time.
    var firstHour: Int {
        switch self {
        case .sydney: return 7
        case .tokyo: return 9
        case .london, .newYork: return 8
        }
    }
}

/// All intervals are half-open. The display time zone never changes market status.
struct FXClock: Sendable {
    let week: DateInterval
    let isTradingWeek: Bool
    private let windows: [FXCity: [DateInterval]]

    init?(at date: Date) {
        guard let eastern = TimeZone(identifier: FXCity.newYork.rawValue) else { return nil }
        var ny = Calendar(identifier: .gregorian)
        ny.timeZone = eastern
        let offset = 1 - ny.component(.weekday, from: date)
        guard let sunday = ny.date(byAdding: .day, value: offset, to: ny.startOfDay(for: date)) else {
            return nil
        }
        var upcoming: [DateInterval] = []
        var sessions: [FXCity: [DateInterval]] = [:]
        // A Friday's last overlap may be over while its New York session is still running.
        for shift in [0, 7] {
            guard let day = ny.date(byAdding: .day, value: shift, to: sunday),
                  let friday = ny.date(byAdding: .day, value: 5, to: day),
                  let start = ny.date(bySettingHour: 17, minute: 0, second: 0, of: day),
                  let end = ny.date(bySettingHour: 17, minute: 0, second: 0, of: friday) else { return nil }
            guard end > date else { continue }
            upcoming.append(DateInterval(start: start, end: end))
            for city in FXCity.allCases {
                guard let zone = TimeZone(identifier: city.rawValue) else { return nil }
                var local = Calendar(identifier: .gregorian)
                local.timeZone = zone
                // New York Sunday midnight is Sunday in all four centres.
                let base = local.startOfDay(for: day)
                for n in 1...5 {
                    guard let tradingDay = local.date(byAdding: .day, value: n, to: base),
                          let open = local.date(bySettingHour: city.firstHour, minute: 0, second: 0, of: tradingDay),
                          let close = local.date(bySettingHour: city.firstHour + 9, minute: 0, second: 0, of: tradingDay)
                    else { return nil }
                    let first = max(open, start)
                    let last = min(close, end)
                    if first < last && date < last {
                        sessions[city, default: []].append(DateInterval(start: first, end: last))
                    }
                }
            }
        }
        guard let firstWeek = upcoming.first else { return nil }
        week = firstWeek
        isTradingWeek = firstWeek.start <= date && date < firstWeek.end
        windows = sessions
    }

    func window(_ city: FXCity) -> DateInterval? {
        windows[city]?.first
    }

    func overlap(_ a: FXCity, _ b: FXCity) -> DateInterval? {
        for left in windows[a] ?? [] {
            for right in windows[b] ?? [] {
                let start = max(left.start, right.start)
                let end = min(left.end, right.end)
                if start < end { return DateInterval(start: start, end: end) }
            }
        }
        return nil
    }
}

