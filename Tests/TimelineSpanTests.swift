import Foundation
import XCTest
@testable import KTimeline

final class TimelineSpanTests: XCTestCase {
    private func bars(_ id: String, _ start: String, _ end: String) throws -> [TradingSpan] {
        MarketClock.spans(try venue(id), from: try utc(start), to: try utc(end))
    }

    func testZeroDurationRangeCannotProduceABar() throws {
        XCTAssertTrue(try bars("NYSE", "2026-06-10 17:00:00", "2026-06-10 17:00:00").isEmpty)
    }

    func testReversedRangeCannotProduceABar() throws {
        XCTAssertTrue(try bars("NYSE", "2026-06-10 18:00:00", "2026-06-10 17:00:00").isEmpty)
    }

    func testQueryEndingAtOpeningBellDoesNotIncludeSession() throws {
        XCTAssertTrue(try bars("NYSE", "2026-06-10 11:00:00", "2026-06-10 13:30:00").isEmpty)
    }

    func testQueryStartingAtFinalBellDoesNotIncludeSession() throws {
        XCTAssertTrue(try bars("NYSE", "2026-06-10 20:00:00", "2026-06-11 00:00:00").isEmpty)
    }

    func testOneSecondQueryReturnsRealEndpointsRatherThanClipping() throws {
        let result = try bars("NYSE", "2026-06-10 17:00:00", "2026-06-10 17:00:01")
        let session = try XCTUnwrap(result.first)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(session.start, try utc("2026-06-10 13:30:00"))
        XCTAssertEqual(session.end, try utc("2026-06-10 20:00:00"))
        XCTAssertTrue(session.isVerified)
    }

    func testLunchDoesNotGetPainted() throws {
        XCTAssertTrue(try bars("SSE", "2026-06-10 03:30:00", "2026-06-10 05:00:00").isEmpty)
    }

    func testOneSecondOverlapEachSideOfLunchIncludesBothSessions() throws {
        let result = try bars("SSE", "2026-06-10 03:29:59", "2026-06-10 05:00:01")
        XCTAssertEqual(result.map { $0.end.timeIntervalSince($0.start) }, [7200, 7200])
        XCTAssertEqual(result.first?.end, try utc("2026-06-10 03:30:00"))
        XCTAssertEqual(result.last?.start, try utc("2026-06-10 05:00:00"))
    }

    func testNextOpenWhileTradingUsesReopeningAfterLunch() throws {
        let result = MarketClock.snapshot(try venue("TSE"), at: try utc("2026-06-10 01:00:00"))
        XCTAssertEqual(result.nextOpen, try utc("2026-06-10 03:30:00"))
        XCTAssertEqual(result.nextClose, try utc("2026-06-10 02:30:00"))
    }

    func testNextCloseDuringLunchUsesAfternoonClose() throws {
        let result = MarketClock.snapshot(try venue("HKEX"), at: try utc("2026-06-10 04:30:00"))
        XCTAssertEqual(result.nextOpen, try utc("2026-06-10 05:00:00"))
        XCTAssertEqual(result.nextClose, try utc("2026-06-10 08:00:00"))
    }

    func testClosedDayNextCloseReflectsUpcomingShortDay() throws {
        let result = MarketClock.snapshot(try venue("NYSE"), at: try utc("2026-11-26 15:00:00"))
        XCTAssertEqual(result.nextClose, try utc("2026-11-27 18:00:00"))
    }

    func testHalfDayReplacesBarAndSuppressesLunch() throws {
        let result = try bars("HKEX", "2026-12-24 00:00:00", "2026-12-24 12:00:00")
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.end, try utc("2026-12-24 04:00:00"))
        XCTAssertTrue(try bars("HKEX", "2026-12-24 04:00:00", "2026-12-24 08:00:00").isEmpty)
    }

    func testGoldenWeekContainsNoMakeupWeekendBars() throws {
        XCTAssertTrue(try bars("SSE", "2026-09-30 07:00:00", "2026-10-08 01:30:00").isEmpty)
    }

    func testMultiDayQueryResolvesBothSidesOfUSSpringDST() throws {
        let spans = try bars("NYSE", "2026-03-06 00:00:00", "2026-03-10 00:00:00")
        let expected = try ["2026-03-06 14:30:00", "2026-03-09 13:30:00"].map { try utc($0) }
        XCTAssertEqual(spans.map(\.start), expected)
    }

    func testNextTradingDayContributesToSundayUTC() throws {
        let spans = try bars("GC", "2026-06-14 21:00:00", "2026-06-14 23:00:00")
        XCTAssertEqual(spans.count, 1)
        XCTAssertEqual(spans.first?.start, try utc("2026-06-14 22:00:00"))
        XCTAssertEqual(spans.first?.end, try utc("2026-06-15 21:00:00"))
    }

    func testPriorTradingDayContributesToSaturdayShanghai() throws {
        let spans = try bars("SHFE", "2026-06-12 16:00:00", "2026-06-12 18:00:00")
        XCTAssertEqual(spans.count, 1)
        XCTAssertEqual(spans.first?.start, try utc("2026-06-12 13:00:00"))
        XCTAssertEqual(spans.first?.end, try utc("2026-06-12 18:30:00"))
    }

    func testUnpublishedCalendarIsNeverPresentedAsConfirmed() throws {
        let spans = try bars("NYSE", "2035-06-13 12:00:00", "2035-06-13 23:00:00")
        let sample = try XCTUnwrap(spans.first)
        XCTAssertFalse(sample.isVerified)
    }

    func testSpotIsContinuousEvenAtUTCNewYear() throws {
        for id in ["BTC", "ETH", "SPOT"] {
            let result = MarketClock.snapshot(try venue(id), at: try utc("2027-01-01 00:00:00"))
            XCTAssertEqual(result.state, .open, id)
            XCTAssertNil(result.nextOpen, id)
            XCTAssertNil(result.nextClose, id)
            XCTAssertNil(result.nextChange, id)
        }
    }

    func testSpotBarsCoverBothRepeatedHoursOnNewYorkFallSunday() throws {
        let day = MarketClock.dayWindow(containing: try utc("2026-11-01 12:00:00"), zone: try venue("NYSE").zone)
        let sessions = MarketClock.spans(try venue("BTC"), from: day.start, to: day.end)
        let seconds = sessions.reduce(0.0) { total, span in
            total + min(day.end, span.end).timeIntervalSince(max(day.start, span.start))
        }
        XCTAssertEqual(seconds, 25 * 3600)
    }
}
