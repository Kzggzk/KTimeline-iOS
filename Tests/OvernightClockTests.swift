import Foundation
import XCTest
@testable import KTimeline

final class OvernightClockTests: XCTestCase {
    // Session dates and calendar dates do not always align.
    func testGoldSundayBeforeSummerReopening() throws {
        try checkClock("GC", "2026-06-14 21:59:59", .weekend,
                       "2026-06-14 22:00:00")
    }

    func testGoldSummerMondayStartsSunday() throws {
        try checkClock("GC", "2026-06-14 22:00:00", .open,
                       "2026-06-15 21:00:00")
    }

    func testGoldWinterMondayStartsSunday() throws {
        try checkClock("GC", "2026-01-11 23:00:00", .open,
                       "2026-01-12 22:00:00")
    }

    func testGoldFridaySettlement() throws {
        try checkClock("GC", "2026-06-12 21:00:00", .closed,
                       "2026-06-14 22:00:00")
    }

    func testGoldDailyMaintenance() throws {
        try checkClock("GC", "2026-06-10 21:00:00", .closed,
                       "2026-06-10 22:00:00")
    }

    func testGoldWinterMaintenance() throws {
        try checkClock("GC", "2026-01-21 22:00:00", .closed,
                       "2026-01-21 23:00:00")
    }

    func testGoldDSTCrossover() throws {
        try checkClock("GC", "2026-03-06 22:00:00", .closed,
                       "2026-03-08 22:00:00")
    }

    func testGoldAutumnCrossover() throws {
        try checkClock("GC", "2026-10-30 21:00:00", .closed,
                       "2026-11-01 23:00:00")
    }

    func testCMEWeekdayTwoMinuteMaintenance() throws {
        try checkClock("CMECRYPTO", "2026-06-10 21:00:00", .breakTime,
                       "2026-06-10 21:02:00")
    }

    func testCMEWeekdayReopening() throws {
        try checkClock("CMECRYPTO", "2026-06-10 21:02:00", .open,
                       "2026-06-11 21:00:00")
    }

    func testCMEWeekendMaintenance() throws {
        try checkClock("CMECRYPTO", "2026-06-13 07:00:00", .breakTime,
                       "2026-06-13 09:00:00")
    }

    func testCMEWeekendContinuousUntilMonday() throws {
        try checkClock("CMECRYPTO", "2026-06-13 09:00:00", .open,
                       "2026-06-15 21:00:00")
    }

    func testShanghaiFuturesMorningIntermission() throws {
        try checkClock("SHFE", "2026-06-10 02:15:00", .breakTime,
                       "2026-06-10 02:30:00")
    }

    func testShanghaiFuturesLunch() throws {
        try checkClock("SHFE", "2026-06-10 03:30:00", .breakTime,
                       "2026-06-10 05:30:00")
    }

    func testShanghaiFuturesNightOpen() throws {
        try checkClock("SHFE", "2026-06-10 13:00:00", .open,
                       "2026-06-10 18:30:00")
    }

    func testShanghaiFuturesNextCivilDay() throws {
        try checkClock("SHFE", "2026-06-10 16:00:00", .open,
                       "2026-06-10 18:30:00")
    }

    func testEnergyFridayNightIntoSaturday() throws {
        try checkClock("INE", "2026-06-12 17:00:00", .open,
                       "2026-06-12 18:30:00")
    }

    func testEnergySaturdayMorningIsClosed() throws {
        try checkClock("INE", "2026-06-12 18:30:00", .weekend,
                       "2026-06-15 01:00:00")
    }

    func testDalianNightEndsBeforeMidnight() throws {
        try checkClock("DCE", "2026-06-10 13:00:00", .open,
                       "2026-06-10 15:00:00")
    }

    func testZhengzhouAfterEveningClose() throws {
        try checkClock("CZCE", "2026-06-10 15:00:00", .closed,
                       "2026-06-11 01:00:00")
    }

    func testIndianMetalsUSSummerClose() throws {
        try checkClock("MCX", "2026-06-10 16:00:00", .open,
                       "2026-06-10 18:00:00")
    }

    func testIndianMetalsUSWinterClose() throws {
        try checkClock("MCX", "2026-01-21 16:00:00", .open,
                       "2026-01-21 18:25:00")
    }
}
