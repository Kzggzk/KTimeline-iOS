import Foundation

enum DayRule: Sendable {
    case regular
    case closed
    case special([Session])
    case shortDayPending
    case unverified
}

enum MarketCalendar {
    /// Dates use the exchange's Gregorian business day. The caller accounts for
    /// weekends except where a venue has explicitly opened a weekend session.
    /// See CALENDARS.md for official notices and the limits of these schedules.
    private struct Schedule: Sendable {
        let closed: Set<String>
        let overrides: [String: DayRule]

        init(_ closures: [String], _ exceptions: [String: DayRule] = [:]) {
            closed = Set(closures)
            overrides = exceptions
        }

        func rule(_ day: String) -> DayRule {
            if let override = overrides[day] { return override }
            return closed.contains(day) ? .closed : .regular
        }
    }

    static func rule(for market: Market, day: String) -> DayRule {
        guard day.utf8.count == 10 else { return .unverified }
        // The NZX notice ends on 4 January. Never infer full-year coverage.
        if market.id == "NZX", day == "2028-01-03" || day == "2028-01-04" {
            return .closed
        }
        if NightBreak.contracts.contains(market.id), day == "2025-12-31" || NightBreak.eves.contains(day) {
            return .special([Session(540, 615), Session(630, 690), Session(810, 900)])
        }
        let years: [String: Schedule]
        switch market.id {
        case "NYSE": years = us
        case "TSX": years = canada
        case "B3": years = brazil
        case "LSE": years = uk
        case "PAR": years = euronext
        case "XETRA": years = germany
        case "SIX": years = swiss
        case "JSE": years = johannesburg
        case "DFM": years = dubai
        case "TADAWUL": years = saudi
        case "NSE": years = india
        case "SSE", "SZSE": years = china
        case "HKEX": years = hongKong
        case "SGX": years = singapore
        case "TSE": years = japan
        case "ASX": years = australia
        case "NZX": years = newZealand
        case "SHFE", "DCE", "CZCE", "INE": years = chinaFutures
        case "KRX": years = korea
        case "BTC", "ETH", "SPOT": return .regular
        default: return .unverified
        }
        let year = String(day.prefix(4))
        guard let schedule = years[year] else { return .unverified }
        return schedule.rule(String(day.suffix(5)))
    }

    // Keys below are month-day in local time. Session endpoints are local
    // minutes and exclude post-market or closing auction extensions.
    private static let us: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "01-19", "02-16", "04-03", "05-25", "06-19", "07-03", "09-07",
            "11-26", "12-25"
        ], [
            "11-27": .special([Session(570, 780)]),
            "12-24": .special([Session(570, 780)])
        ]),
        "2027": Schedule([
            "01-01", "01-18", "02-15", "03-26", "05-31", "06-18", "07-05", "09-06",
            "11-25", "12-24"
        ], [
            "11-26": .special([Session(570, 780)])
        ]),
        // NYSE does not observe a substitute holiday for Saturday, Jan 1.
        "2028": Schedule([
            "01-17", "02-21", "04-14", "05-29", "06-19", "07-04", "09-04",
            "11-23", "12-25"
        ], [
            "07-03": .special([Session(570, 780)]),
            "11-24": .special([Session(570, 780)])
        ])
    ]

    private static let canada: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "02-16", "04-03", "05-18", "07-01", "08-03", "09-07", "10-12",
            "12-25", "12-28"
        ], [
            "12-24": .special([Session(570, 780)])
        ]),
        "2027": Schedule([
            "01-01", "02-15", "03-26", "05-24", "07-01", "08-02", "09-06", "10-11",
            "12-27", "12-28"
        ], [
            "12-24": .special([Session(570, 780)])
        ])
    ]

    private static let brazil: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "02-16", "02-17", "04-03", "04-21", "05-01", "06-04", "09-07",
            "10-12", "11-02", "11-20", "12-24", "12-25", "12-31"
        ], [
            "02-18": .special([Session(780, 1075)])
        ]),
        "2027": Schedule([
            "01-01", "02-08", "02-09", "03-26", "04-21", "05-27", "09-07", "10-12",
            "11-02", "11-15", "12-24", "12-31"
        ], [
            "02-10": .special([Session(780, 1075)])
        ])
    ]

    private static let uk: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "04-03", "04-06", "05-04", "05-25", "08-31", "12-25", "12-28"
        ], [
            "12-24": .special([Session(480, 750)]),
            "12-31": .special([Session(480, 750)])
        ]),
        "2027": Schedule([
            "01-01", "03-26", "03-29", "05-03", "05-31", "08-30", "12-27", "12-28"
        ], [
            "12-24": .special([Session(480, 750)]),
            "12-31": .special([Session(480, 750)])
        ])
    ]

    private static let euronext: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "04-03", "04-06", "05-01", "12-25"
        ], [
            "12-24": .shortDayPending,
            "12-31": .shortDayPending
        ]),
        "2027": Schedule([
            "01-01", "03-26", "03-29"
        ], [
            "12-24": .shortDayPending,
            "12-31": .shortDayPending
        ])
    ]

    private static let germany: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "04-03", "04-06", "05-01", "12-24", "12-25", "12-31"
        ], [
            "12-30": .special([Session(540, 840)])
        ]),
        "2027": Schedule([
            "01-01", "03-26", "03-29", "12-24", "12-31"
        ], [
            "12-30": .unverified
        ])
    ]

    private static let swiss: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "01-02", "04-03", "04-06", "05-01", "05-14", "05-25", "12-24",
            "12-25", "12-31"
        ])
    ]

    private static let johannesburg: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "04-03", "04-06", "04-27", "05-01", "06-16", "08-10", "09-24",
            "12-16", "12-25"
        ], [
            "12-24": .special([Session(540, 710)]),
            "12-31": .special([Session(540, 710)])
        ])
    ]

    private static let dubai: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "03-02", "03-03", "03-19", "03-20", "05-26", "05-27", "05-28",
            "05-29", "06-15", "08-28", "12-02", "12-03"
        ])
    ]

    private static let saudi: [String: Schedule] = [
        "2026": Schedule([
            "02-22", "03-17", "03-18", "03-19", "03-22", "03-23", "05-24", "05-25",
            "05-26", "05-27", "05-28", "09-23"
        ]),
        "2027": Schedule([
            "02-22", "03-07", "03-08", "03-09", "03-10", "03-11", "05-16", "05-17",
            "05-18", "05-19", "05-20", "09-23"
        ])
    ]

    private static let india: [String: Schedule] = [
        "2026": Schedule([
            "01-15", "01-26", "03-03", "03-26", "03-31", "04-03", "04-14", "05-01",
            "05-28", "06-26", "09-14", "10-02", "10-20", "11-10", "11-24", "12-25"
        ], [
            "02-01": .special([Session(555, 930)]),
            "11-08": .special([Session(860, 930)])
        ])
    ]

    private static let china: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "01-02", "02-16", "02-17", "02-18", "02-19", "02-20", "02-23",
            "04-06", "05-01", "05-04", "05-05", "06-19", "09-25", "10-01", "10-02",
            "10-05", "10-06", "10-07"
        ])
    ]

    private static let hongKong: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "02-17", "02-18", "02-19", "04-03", "04-06", "04-07", "05-01",
            "05-25", "06-19", "07-01", "10-01", "10-19", "12-25"
        ], [
            "02-16": .special([Session(570, 720)]),
            "12-24": .special([Session(570, 720)]),
            "12-31": .special([Session(570, 720)])
        ]),
        "2027": Schedule([
            "01-01", "02-08", "02-09", "03-26", "03-29", "04-05", "05-13", "06-09",
            "07-01", "09-16", "10-01", "10-08", "12-27"
        ], [
            "02-05": .special([Session(570, 720)]),
            "12-24": .special([Session(570, 720)]),
            "12-31": .special([Session(570, 720)])
        ])
    ]

    private static let singapore: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "02-17", "02-18", "04-03", "05-01", "05-27", "06-01", "08-10",
            "11-09", "12-25"
        ], [
            "02-16": .special([Session(540, 720)]),
            "12-24": .special([Session(540, 720)]),
            "12-31": .special([Session(540, 720)])
        ]),
        "2027": Schedule([
            "01-01", "02-08", "03-10", "03-26", "05-17", "05-20", "08-09", "10-28"
        ], [
            "02-05": .special([Session(540, 720)]),
            "12-24": .special([Session(540, 720)]),
            "12-31": .special([Session(540, 720)])
        ])
    ]

    private static let japan: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "01-02", "01-12", "02-11", "02-23", "03-20", "04-29", "05-04",
            "05-05", "05-06", "07-20", "08-11", "09-21", "09-22", "09-23", "10-12",
            "11-03", "11-23", "12-31"
        ]),
        "2027": Schedule([
            "01-01", "01-11", "02-11", "02-23", "03-22", "04-29", "05-03", "05-04",
            "05-05", "07-19", "08-11", "09-20", "09-23", "10-11", "11-03", "11-23",
            "12-31"
        ])
    ]

    private static let australia: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "01-26", "04-03", "04-06", "06-08", "12-25", "12-28"
        ], [
            "12-24": .special([Session(600, 850)]),
            "12-31": .special([Session(600, 850)])
        ]),
        "2027": Schedule([
            "01-01", "01-26", "03-26", "03-29", "06-14", "12-27", "12-28"
        ], [
            "12-24": .special([Session(600, 850)]),
            "12-31": .special([Session(600, 850)])
        ])
    ]

    private static let newZealand: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "01-02", "02-06", "04-03", "04-06", "04-27", "06-01", "07-10",
            "10-26", "12-25", "12-28"
        ], [
            "12-24": .special([Session(600, 765)]),
            "12-31": .special([Session(600, 765)])
        ]),
        "2027": Schedule([
            "01-01", "01-04", "02-08", "03-26", "03-29", "04-26", "06-07", "06-25",
            "10-25", "12-27", "12-28"
        ], [
            "12-24": .shortDayPending,
            "12-31": .shortDayPending
        ])
    ]

    private static let chinaFutures: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "01-02", "02-16", "02-17", "02-18", "02-19", "02-20", "02-23",
            "04-06", "05-01", "05-04", "05-05", "06-19", "09-25", "10-01", "10-02",
            "10-05", "10-06", "10-07"
        ], [
            "02-13": .special([Session(540, 615), Session(630, 690), Session(810, 900)]),
            "04-03": .special([Session(540, 615), Session(630, 690), Session(810, 900)]),
            "04-30": .special([Session(540, 615), Session(630, 690), Session(810, 900)]),
            "06-18": .special([Session(540, 615), Session(630, 690), Session(810, 900)]),
            "09-24": .special([Session(540, 615), Session(630, 690), Session(810, 900)]),
            "09-30": .special([Session(540, 615), Session(630, 690), Session(810, 900)])
        ]),
        // Weekends, including make-up work days, are already closed.
        "2027": Schedule([
            "01-01", "02-05", "02-08", "02-09", "02-10", "02-11", "02-12",
            "04-05", "05-03", "05-04", "05-05", "06-09", "09-15",
            "10-01", "10-04", "10-05", "10-06", "10-07"
        ], [
            "12-31": .unverified
        ])
    ]

    private static let korea: [String: Schedule] = [
        "2026": Schedule([
            "01-01", "02-16", "02-17", "02-18", "03-02", "05-01", "05-05", "05-25",
            "06-03", "07-17", "08-17", "09-24", "09-25", "10-05", "10-09", "12-25",
            "12-31"
        ], [
            "01-02": .special([Session(600, 930)]),
            "11-19": .special([Session(600, 990)])
        ])
    ]
}
