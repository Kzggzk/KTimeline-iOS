import Foundation
import XCTest
@testable import KTimeline

final class NightBreakTests: XCTestCase {
    private let ids = ["SHFE", "INE", "DCE", "CZCE"]
    private let fixtures = [
        ("2026-12-31", "2027-01-04"), ("2027-02-04", "2027-02-15"),
        ("2027-04-02", "2027-04-06"), ("2027-04-30", "2027-05-06"),
        ("2027-06-08", "2027-06-10"), ("2027-09-14", "2027-09-16"),
        ("2027-09-30", "2027-10-08")
    ]

    func testEveryPublishedNightSuspensionAndReopening() throws {
        for id in ids {
            let market = try venue(id)
            for (eve, resume) in fixtures {
                try checkClock(id, eve + " 06:59:59", .open, eve + " 07:00:00", verified: true, short: true)
                try checkClock(id, eve + " 07:00:00", .closed, resume + " 01:00:00", verified: true, short: true)
                try checkClock(id, eve + " 13:00:00", .closed, resume + " 01:00:00", verified: true, short: true)
                let bars = MarketClock.spans(market, from: try utc(eve + " 07:00:00"),
                                             to: try utc(resume + " 01:00:00"))
                XCTAssertTrue(bars.isEmpty, id + " " + eve)
            }
        }
    }

    func testNoTradeOnAnyOfTheEighteenWeekdayClosures() throws {
        for day in ["01-01", "02-05", "02-08", "02-09", "02-10", "02-11", "02-12",
                    "04-05", "05-03", "05-04", "05-05", "06-09", "09-15",
                    "10-01", "10-04", "10-05", "10-06", "10-07"] {
            for id in ids { try checkHoliday(id, "2027-" + day) }
        }
    }

    func testCalendarAgreesWithAllFourContracts() throws {
        XCTAssertEqual(NightBreak.common.count, 7)
        for id in ids {
            let schedule = NightBreak.schedule(for: try venue(id))
            XCTAssertEqual(schedule.count, fixtures.count)
            for (row, pair) in zip(schedule, fixtures) {
                XCTAssertEqual(row.close, try utc(pair.0 + " 07:00:00"))
                XCTAssertEqual(row.reopen, try utc(pair.1 + " 01:00:00"))
                XCTAssertEqual(row.night, try utc(pair.1 + " 13:00:00"))
            }
        }
    }

    func testNightBeforeEveStillRunsPastMidnight() throws {
        for id in ["SHFE", "INE"] {
            try checkClock(id, "2027-02-03 18:29:59", .open, "2027-02-03 18:30:00", verified: true)
            try checkClock(id, "2027-02-03 18:30:00", .closed, "2027-02-04 01:00:00", verified: true)
        }
    }

    func testFridayNightAfterNationalDayUsesContractSpecificClose() throws {
        for id in ids {
            let close = ["DCE", "CZCE"].contains(id) ? "15:00:00" : "18:30:00"
            try checkClock(id, "2027-10-08 13:00:00", .open, "2027-10-08 " + close, verified: true)
        }
    }

    func testMakeUpWorkWeekendsHaveNoDaySession() throws {
        for day in ["01-31", "02-14", "05-08", "09-26", "10-09"] {
            for id in ids {
                let snap = MarketClock.snapshot(try venue(id), at: try utc("2027-" + day + " 02:00:00"))
                XCTAssertEqual(snap.state, .weekend)
            }
        }
    }

    func testNewYorkDatesRespectStandardAndDaylightTime() throws {
        let ny = try venue("NYSE").zone
        let winter = try XCTUnwrap(NightBreak.common.first)
        let summer = try XCTUnwrap(NightBreak.common.last)
        XCTAssertEqual(MarketClock.localDateKey(winter.reopen, zone: ny), "2027-01-03")
        XCTAssertEqual(ClockText.hm(winter.reopen, ny), "20:00")
        XCTAssertEqual(ClockText.hm(winter.night, ny), "08:00")
        XCTAssertEqual(MarketClock.localDateKey(summer.reopen, zone: ny), "2027-10-07")
        XCTAssertEqual(ClockText.hm(summer.reopen, ny), "21:00")
        XCTAssertEqual(ClockText.hm(summer.night, ny), "09:00")
    }

    func testNoLeakingIntoOtherMarketsOrNextNotice() throws {
        for id in ["SSE", "SZSE", "GC", "CL"] {
            let market = try venue(id)
            XCTAssertTrue(NightBreak.schedule(for: market).isEmpty)
            XCTAssertFalse(MarketClock.snapshot(market, at: try utc("2027-02-05 02:00:00")).isVerified)
        }
        for id in ids {
            XCTAssertFalse(MarketClock.snapshot(try venue(id), at: try utc("2027-12-31 02:00:00")).isVerified)
        }
    }
}
