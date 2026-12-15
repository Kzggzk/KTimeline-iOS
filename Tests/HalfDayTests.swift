import Foundation
import XCTest
@testable import KTimeline

final class HalfDayTests: XCTestCase {
    func testUnresolvedHoursNeverPaintAFullDay() throws {
        for (id, dates) in [
            ("PAR", ["2026-12-24", "2026-12-31", "2027-12-24", "2027-12-31"]),
            ("NZX", ["2027-12-24", "2027-12-31"])
        ] {
            let market = try venue(id)
            for key in dates {
                let time = try utc(key + (id == "NZX" ? " 02:00:00" : " 15:00:00"))
                let day = MarketClock.dayWindow(containing: time, zone: market.zone)
                let snapshot = MarketClock.snapshot(market, at: time)
                XCTAssertEqual(snapshot.state, .unknown, key)
                XCTAssertTrue(snapshot.isShortDay)
                XCTAssertFalse(snapshot.isVerified)
                XCTAssertNil(snapshot.nextOpen)
                XCTAssertNil(snapshot.nextClose)
                XCTAssertNil(snapshot.nextChange)
                XCTAssertTrue(MarketClock.spans(market, from: day.start, to: day.end).isEmpty)
            }
        }
    }

    func testDoNotCountPastUnresolvedParisSession() throws {
        let venueParis = try venue("PAR")
        let before = MarketClock.snapshot(venueParis, at: try utc("2026-12-23 16:29:59"))
        XCTAssertEqual(before.state, .open)
        XCTAssertTrue(before.isVerified)
        XCTAssertEqual(before.nextChange, try utc("2026-12-23 16:30:00"))
        XCTAssertNil(before.nextOpen)
        let after = MarketClock.snapshot(venueParis, at: try utc("2026-12-23 16:30:00"))
        XCTAssertEqual(after.state, .closed)
        XCTAssertNil(after.nextChange)
        XCTAssertFalse(after.isVerified)
    }

    func testCalendarStillListsPendingParisDatesAndReopening() throws {
        let plan = SessionChanges(market: try venue("PAR"), from: try utc("2026-12-14 02:00:00"))
        let pending = plan.entries.filter {
            if case .shortDayPending = $0.kind { return true }
            return false
        }
        XCTAssertEqual(pending.map { $0.id }, ["2026-12-24", "2026-12-31"])
        let christmas = try XCTUnwrap(plan.entries.first { $0.id == "2026-12-25" })
        guard case .holiday(let reopens) = christmas.kind else { return XCTFail("Expected holiday") }
        XCTAssertEqual(reopens, try utc("2026-12-28 08:00:00"))
    }

    func testParisResumesOrdinaryCountdownAfterPendingDay() throws {
        try checkClock("PAR", "2026-12-24 23:00:00", .holiday, "2026-12-28 08:00:00", verified: true)
    }

    func testAucklandLocalDateStartsOnPreviousUTCDay() throws {
        let nzx = try venue("NZX")
        let before = MarketClock.snapshot(nzx, at: try utc("2027-12-23 10:59:59"))
        let midnight = MarketClock.snapshot(nzx, at: try utc("2027-12-23 11:00:00"))
        XCTAssertEqual(before.state, .closed)
        XCTAssertNil(before.nextChange)
        XCTAssertEqual(midnight.state, .unknown)
        XCTAssertTrue(midnight.isShortDay)
    }

    func testNZXSubstitutionsDoNotCertifyAllOf2028() throws {
        try checkHoliday("NZX", "2028-01-03")
        try checkHoliday("NZX", "2028-01-04")
        let nzx = try venue("NZX")
        let plan = SessionChanges(market: nzx, from: try utc("2028-01-02 11:00:00"))
        XCTAssertTrue(plan.hasGaps)
        XCTAssertEqual(plan.entries.map { $0.id }, ["2028-01-03", "2028-01-04"])
        for entry in plan.entries {
            guard case .holiday(let opening) = entry.kind else { return XCTFail("Expected substitute holiday") }
            XCTAssertNil(opening)
        }
        XCTAssertFalse(MarketClock.snapshot(nzx, at: try utc("2028-01-04 22:00:00")).isVerified)
    }

    func testPreviousNZXShortSessionStillHasExactBoundary() throws {
        try checkClock("NZX", "2026-12-23 23:44:59", .open, "2026-12-23 23:45:00", verified: true, short: true)
    }
}
