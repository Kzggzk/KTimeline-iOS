import Foundation
import XCTest
@testable import KTimeline

final class SessionChangesTests: XCTestCase {
    func testNYSE2028Closures() throws {
        for date in ["01-17", "02-21", "04-14", "05-29", "06-19", "07-04", "09-04", "11-23", "12-25"] {
            try checkHoliday("NYSE", "2028-" + date)
        }
    }

    func testNoNewYearSubstitution() throws {
        try checkClock("NYSE", "2027-12-31 20:59:59", .open, "2027-12-31 21:00:00", verified: true)
        try checkClock("NYSE", "2028-01-03 14:30:00", .open, "2028-01-03 21:00:00", verified: true)
    }

    func testSummerCloseAndJulyFourth() throws {
        try checkClock("NYSE", "2028-07-03 16:59:59", .open, "2028-07-03 17:00:00", verified: true, short: true)
        try checkClock("NYSE", "2028-07-03 17:00:00", .closed, "2028-07-05 13:30:00", verified: true)
        try checkClock("NYSE", "2028-07-03 17:00:01", .closed, "2028-07-05 13:30:00", verified: true)
    }

    func testWinterCloseAndWeekend() throws {
        try checkClock("NYSE", "2028-11-24 17:59:59", .open, "2028-11-24 18:00:00", verified: true, short: true)
        try checkClock("NYSE", "2028-11-24 18:00:00", .closed, "2028-11-27 14:30:00", verified: true)
        try checkClock("NYSE", "2028-11-24 18:00:01", .closed, "2028-11-27 14:30:00", verified: true)
    }

    func testPreviewStartsOnExchangeDate() throws {
        let plan = SessionChanges(market: try venue("NYSE"), from: try utc("2026-12-14 02:00:00"))
        XCTAssertEqual(plan.firstDay, "2026-12-13")
        XCTAssertEqual(plan.lastDay, "2027-03-12")
        XCTAssertFalse(plan.hasGaps)
        XCTAssertEqual(plan.entries.map { $0.id }, ["2026-12-24", "2026-12-25", "2027-01-01", "2027-01-18", "2027-02-15"])
        let holiday = try XCTUnwrap(plan.entries.first { $0.id == "2026-12-25" })
        guard case .holiday(let reopens) = holiday.kind else { return XCTFail("Expected Christmas") }
        XCTAssertEqual(reopens, try utc("2026-12-28 14:30:00"))
    }

    func testCalendarCrossesLeapDayAndSpringDST() throws {
        let plan = SessionChanges(market: try venue("NYSE"), from: try utc("2028-01-02 15:00:00"))
        XCTAssertEqual(plan.lastDay, "2028-03-31")
        XCTAssertEqual(plan.entries.map { $0.id }, ["2028-01-17", "2028-02-21"])
    }

    func testNoImpliedCoverageBeyondLastPublication() throws {
        let plan = SessionChanges(market: try venue("NYSE"), from: try utc("2028-12-26 15:00:00"))
        XCTAssertTrue(plan.hasGaps)
        XCTAssertTrue(plan.entries.isEmpty)
    }

    func testBeijingRolloverInBothSeasons() throws {
        var beijing = Calendar(identifier: .gregorian)
        beijing.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Shanghai"))
        for (date, target, hour) in [("2028-07-03", "2028-07-04", 1), ("2028-11-24", "2028-11-25", 2)] {
            let plan = SessionChanges(market: try venue("NYSE"), from: try utc(date + " 12:00:00"))
            let entry = try XCTUnwrap(plan.entries.first)
            XCTAssertEqual(entry.id, date)
            guard case .special(let start, let end) = entry.kind else { return XCTFail("Expected short day") }
            XCTAssertEqual(end.timeIntervalSince(start), 12600)
            XCTAssertEqual(MarketClock.localDateKey(end, zone: beijing.timeZone), target)
            XCTAssertEqual(beijing.component(.hour, from: end), hour)
            XCTAssertEqual(beijing.component(.minute, from: end), 0)
        }
    }

    func testHongKongLunchDoesNotBecomeTheClose() throws {
        let plan = SessionChanges(market: try venue("HKEX"), from: try utc("2026-12-23 22:00:00"))
        let entry = try XCTUnwrap(plan.entries.first)
        guard case .special(let opens, let closes) = entry.kind else { return XCTFail("Expected half day") }
        XCTAssertEqual(opens, try utc("2026-12-24 01:30:00"))
        XCTAssertEqual(closes, try utc("2026-12-24 04:00:00"))
    }
}
