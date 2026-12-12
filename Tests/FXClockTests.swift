import Foundation
import XCTest
@testable import KTimeline

final class FXClockTests: XCTestCase {
    private func clock(_ when: String, file: StaticString = #filePath, line: UInt = #line) throws -> FXClock {
        try XCTUnwrap(FXClock(at: utc(when)), file: file, line: line)
    }

    private func compare(_ interval: DateInterval?, _ start: String, _ end: String,
                         file: StaticString = #filePath, line: UInt = #line) throws {
        let window = try XCTUnwrap(interval, file: file, line: line)
        XCTAssertEqual(window.start, try utc(start), file: file, line: line)
        XCTAssertEqual(window.end, try utc(end), file: file, line: line)
    }

    func testWinterTradingWeekOpensAtFiveNewYorkTime() throws {
        let result = try clock("2026-01-11 22:00:00")
        XCTAssertTrue(result.isTradingWeek)
        try compare(result.week, "2026-01-11 22:00:00", "2026-01-16 22:00:00")
    }

    func testSummerTradingWeekOpensOneUTCHourEarlier() throws {
        let result = try clock("2026-06-14 21:00:00")
        XCTAssertTrue(result.isTradingWeek)
        try compare(result.week, "2026-06-14 21:00:00", "2026-06-19 21:00:00")
    }

    func testSundaySecondBeforeOpenBelongsToWeekend() throws {
        let result = try clock("2026-06-14 20:59:59")
        XCTAssertFalse(result.isTradingWeek)
        XCTAssertEqual(result.week.start, try utc("2026-06-14 21:00:00"))
    }

    func testLastFridaySecondIsStillTrading() throws {
        let result = try clock("2026-06-12 20:59:59")
        XCTAssertTrue(result.isTradingWeek)
        XCTAssertEqual(result.week.end, try utc("2026-06-12 21:00:00"))
    }

    func testFridayAtCloseAdvancesToSunday() throws {
        let result = try clock("2026-06-12 21:00:00")
        XCTAssertFalse(result.isTradingWeek)
        XCTAssertEqual(result.week.start, try utc("2026-06-14 21:00:00"))
    }

    func testSpringWeekendIsFortySevenHours() throws {
        let closing = try utc("2026-03-06 22:00:00")
        let result = try XCTUnwrap(FXClock(at: closing))
        XCTAssertEqual(result.week.start.timeIntervalSince(closing), 47 * 3600)
    }

    func testFallWeekendIsFortyNineHours() throws {
        let closing = try utc("2026-10-30 21:00:00")
        let result = try XCTUnwrap(FXClock(at: closing))
        XCTAssertEqual(result.week.start.timeIntervalSince(closing), 49 * 3600)
    }

    func testTokyoDeskUsesJapaneseTimeDuringNorthernSummer() throws {
        let result = try clock("2026-06-10 02:00:00")
        try compare(result.window(.tokyo), "2026-06-10 00:00:00", "2026-06-10 09:00:00")
    }

    func testSydneyMondayDeskStartsAtFXOpenWhenOtherwiseEarlier() throws {
        let result = try clock("2026-01-11 19:00:00")
        try compare(result.window(.sydney), "2026-01-11 22:00:00", "2026-01-12 05:00:00")
    }

    func testAustralianWinterSydneyWindowCrossesUTCMidnight() throws {
        let result = try clock("2026-06-10 02:00:00")
        try compare(result.window(.sydney), "2026-06-09 21:00:00", "2026-06-10 06:00:00")
    }

    func testSydneyTokyoSummerOverlap() throws {
        let result = try clock("2026-01-21 02:00:00")
        try compare(result.overlap(.sydney, .tokyo), "2026-01-21 00:00:00", "2026-01-21 05:00:00")
    }

    func testTokyoLondonOverlapDuringBritishSummer() throws {
        let result = try clock("2026-06-10 06:30:00")
        try compare(result.overlap(.tokyo, .london), "2026-06-10 07:00:00", "2026-06-10 09:00:00")
    }

    func testTokyoLondonOverlapDuringBritishWinter() throws {
        let result = try clock("2026-01-21 08:00:00")
        try compare(result.overlap(.tokyo, .london), "2026-01-21 08:00:00", "2026-01-21 09:00:00")
    }

    func testNewYorkLondonOverlapBothInSummer() throws {
        let result = try clock("2026-06-10 13:00:00")
        try compare(result.overlap(.london, .newYork), "2026-06-10 12:00:00", "2026-06-10 16:00:00")
    }

    func testNewYorkLondonOverlapBothInWinter() throws {
        let result = try clock("2026-01-21 13:00:00")
        try compare(result.overlap(.london, .newYork), "2026-01-21 13:00:00", "2026-01-21 17:00:00")
    }

    func testNewYorkLondonOverlapExtendsDuringSpringDSTMismatch() throws {
        let result = try clock("2026-03-11 13:00:00")
        try compare(result.overlap(.london, .newYork), "2026-03-11 12:00:00", "2026-03-11 17:00:00")
    }

    func testNewYorkLondonOverlapExtendsDuringAutumnDSTMismatch() throws {
        let result = try clock("2026-10-28 13:00:00")
        try compare(result.overlap(.newYork, .london), "2026-10-28 12:00:00", "2026-10-28 17:00:00")
    }

    func testEndOfOverlapShowsNextTradingDay() throws {
        let result = try clock("2026-06-10 16:00:00")
        try compare(result.overlap(.newYork, .london), "2026-06-11 12:00:00", "2026-06-11 16:00:00")
    }

    func testFridayLateNewYorkSessionFindsNextMondayOverlap() throws {
        let result = try clock("2026-06-12 20:59:59")
        try compare(result.overlap(.newYork, .london), "2026-06-15 12:00:00", "2026-06-15 16:00:00")
    }

    func testNoFabricatedOverlapBetweenNewYorkAndTokyo() throws {
        XCTAssertNil(try clock("2026-06-10 12:00:00").overlap(.tokyo, .newYork))
    }
}
