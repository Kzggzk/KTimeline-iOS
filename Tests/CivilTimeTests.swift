import Foundation
import XCTest
@testable import KTimeline

final class CivilTimeTests: XCTestCase {
    private func window(_ name: String, _ input: String, _ start: String, _ end: String,
                        _ hours: Double, file: StaticString = #filePath, line: UInt = #line) throws {
        let zone = try XCTUnwrap(TimeZone(identifier: name), file: file, line: line)
        let day = MarketClock.dayWindow(containing: try utc(input), zone: zone)
        XCTAssertEqual(day.start, try utc(start), file: file, line: line)
        XCTAssertEqual(day.end, try utc(end), file: file, line: line)
        XCTAssertEqual(day.duration, hours * 3600, file: file, line: line)
        let following = MarketClock.dayWindow(containing: day.end, zone: zone)
        XCTAssertEqual(following.start, day.end, file: file, line: line)
    }

    func testNewYorkSpringDayIs23Hours() throws {
        try window("America/New_York", "2026-03-08 07:00:00", "2026-03-08 05:00:00", "2026-03-09 04:00:00", 23)
    }

    func testNewYorkFallDayIs25Hours() throws {
        try window("America/New_York", "2026-11-01 05:00:00", "2026-11-01 04:00:00", "2026-11-02 05:00:00", 25)
    }

    func testFirstAndSecondOneThirtyAreDistinctOnSameAxis() throws {
        let zone = try venue("NYSE").zone
        let first = try utc("2026-11-01 05:30:00")
        let second = try utc("2026-11-01 06:30:00")
        let day = MarketClock.dayWindow(containing: first, zone: zone)
        XCTAssertEqual(day, MarketClock.dayWindow(containing: second, zone: zone))
        XCTAssertEqual(first.timeIntervalSince(day.start), 5400)
        XCTAssertEqual(second.timeIntervalSince(day.start), 9000)
    }

    func testLondonSpringDayIs23Hours() throws {
        try window("Europe/London", "2026-03-29 07:00:00", "2026-03-29 00:00:00", "2026-03-29 23:00:00", 23)
    }

    func testBerlinFallDayIs25Hours() throws {
        try window("Europe/Berlin", "2026-10-25 12:00:00", "2026-10-24 22:00:00", "2026-10-25 23:00:00", 25)
    }

    func testSydneyAutumnRunsLonger() throws {
        try window("Australia/Sydney", "2026-04-05 03:00:00", "2026-04-04 13:00:00", "2026-04-05 14:00:00", 25)
    }

    func testSydneySpringRunsShorter() throws {
        try window("Australia/Sydney", "2026-10-04 03:00:00", "2026-10-03 14:00:00", "2026-10-04 13:00:00", 23)
    }

    func testHalfHourDSTShiftNotRoundedToWholeHour() throws {
        try window("Australia/Lord_Howe", "2026-10-04 00:00:00", "2026-10-03 13:30:00", "2026-10-04 13:00:00", 23.5)
    }

    func testIndianHalfHourZone() throws {
        try window("Asia/Kolkata", "2026-06-10 00:00:00", "2026-06-09 18:30:00", "2026-06-10 18:30:00", 24)
    }

    func testKathmanduQuarterHourZone() throws {
        try window("Asia/Kathmandu", "2026-06-10 15:00:00", "2026-06-09 18:15:00", "2026-06-10 18:15:00", 24)
    }

    func testLeapDayMidnightBoundary() throws {
        try window("Asia/Shanghai", "2028-02-29 15:59:59", "2028-02-28 16:00:00", "2028-02-29 16:00:00", 24)
    }

    func testPacificDateLineNearNewYear() throws {
        let instant = try utc("2026-12-31 10:00:00")
        let east = try XCTUnwrap(TimeZone(identifier: "Pacific/Kiritimati"))
        let west = try XCTUnwrap(TimeZone(identifier: "Pacific/Pago_Pago"))
        XCTAssertEqual(MarketClock.localDateKey(instant, zone: east), "2027-01-01")
        XCTAssertEqual(MarketClock.localDateKey(instant, zone: west), "2026-12-30")
    }

    func testExchangeTimeNotPhoneDateSelectsHoliday() throws {
        let instant = try utc("2026-06-30 17:00:00")
        let hongKong = try venue("HKEX")
        let toronto = try venue("TSX")
        XCTAssertEqual(MarketClock.snapshot(hongKong, at: instant).state, .holiday)
        XCTAssertEqual(MarketClock.snapshot(toronto, at: instant).state, .open)
        XCTAssertEqual(MarketClock.localDateKey(instant, zone: hongKong.zone), "2026-07-01")
        XCTAssertEqual(MarketClock.localDateKey(instant, zone: toronto.zone), "2026-06-30")
    }
}
