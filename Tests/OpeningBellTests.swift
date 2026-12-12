import Foundation
import XCTest
@testable import KTimeline

final class OpeningBellTests: XCTestCase {
    // New York. All dates and times below are absolute UTC instants.
    func testWinterOneSecondBeforeOpening() throws {
        try checkClock("NYSE", "2026-01-21 14:29:59", .closed,
                       "2026-01-21 14:30:00", verified: true)
    }

    func testWinterOpeningBell() throws {
        try checkClock("NYSE", "2026-01-21 14:30:00", .open,
                       "2026-01-21 21:00:00", verified: true, short: false)
    }

    func testWinterFinalSecond() throws {
        try checkClock("NYSE", "2026-01-21 20:59:59", .open,
                       "2026-01-21 21:00:00")
    }

    func testWinterCloseIsExcluded() throws {
        try checkClock("NYSE", "2026-01-21 21:00:00", .closed,
                       "2026-01-22 14:30:00")
    }

    func testFridayAfterCloseUsesSummerMonday() throws {
        try checkClock("NYSE", "2026-03-06 21:00:00", .closed,
                       "2026-03-09 13:30:00")
    }

    func testFridayEveningInNewYorkIsSaturdayUTC() throws {
        try checkClock("NYSE", "2026-03-07 04:59:59", .closed,
                       "2026-03-09 13:30:00")
    }

    func testWeekendBeginsAtLocalMidnight() throws {
        try checkClock("NYSE", "2026-03-07 05:00:00", .weekend,
                       "2026-03-09 13:30:00")
    }

    func testSpringClockTransitionIsNotAnOpening() throws {
        try checkClock("NYSE", "2026-03-08 07:00:00", .weekend,
                       "2026-03-09 13:30:00")
    }

    func testFirstSummerOpening() throws {
        try checkClock("NYSE", "2026-03-09 13:30:00", .open,
                       "2026-03-09 20:00:00")
    }

    func testSummerLastSecond() throws {
        try checkClock("NYSE", "2026-06-10 19:59:59", .open,
                       "2026-06-10 20:00:00")
    }

    func testSummerClosingBell() throws {
        try checkClock("NYSE", "2026-06-10 20:00:00", .closed,
                       "2026-06-11 13:30:00")
    }

    func testAutumnFridayEndsInDaylightTime() throws {
        try checkClock("NYSE", "2026-10-30 19:59:59", .open,
                       "2026-10-30 20:00:00")
    }

    func testFridayAfterCloseUsesWinterMonday() throws {
        try checkClock("NYSE", "2026-10-30 20:00:00", .closed,
                       "2026-11-02 14:30:00")
    }

    func testFallRepeatedHourDoesNotOpen() throws {
        try checkClock("NYSE", "2026-11-01 06:30:00", .weekend,
                       "2026-11-02 14:30:00")
    }

    func testFirstWinterOpening() throws {
        try checkClock("NYSE", "2026-11-02 14:30:00", .open,
                       "2026-11-02 21:00:00")
    }

    func testSummerOpeningNextYear() throws {
        try checkClock("NYSE", "2027-06-10 13:30:00", .open,
                       "2027-06-10 20:00:00", verified: true)
    }

    func testDistantDateKeepsEstimatedSessions() throws {
        try checkClock("NYSE", "2035-06-13 13:30:00", .open,
                       "2035-06-13 20:00:00", verified: false)
    }

    // Shanghai, Shenzhen, Hong Kong and Tokyo observe different midday pauses.
    func testShanghaiOpening() throws {
        try checkClock("SSE", "2026-06-10 01:30:00", .open,
                       "2026-06-10 03:30:00", verified: true)
    }

    func testShanghaiMorningFinalSecond() throws {
        try checkClock("SSE", "2026-06-10 03:29:59", .open,
                       "2026-06-10 03:30:00")
    }

    func testShanghaiLunchIsNinetyMinutes() throws {
        try checkClock("SSE", "2026-06-10 03:30:00", .breakTime,
                       "2026-06-10 05:00:00")
    }

    func testShanghaiLunchFinalSecond() throws {
        try checkClock("SSE", "2026-06-10 04:59:59", .breakTime,
                       "2026-06-10 05:00:00")
    }

    func testShanghaiAfternoonOpening() throws {
        try checkClock("SSE", "2026-06-10 05:00:00", .open,
                       "2026-06-10 07:00:00")
    }

    func testShanghaiClose() throws {
        try checkClock("SSE", "2026-06-10 07:00:00", .closed,
                       "2026-06-11 01:30:00")
    }

    func testShenzhenFridayAfternoon() throws {
        try checkClock("SZSE", "2026-06-12 06:59:59", .open,
                       "2026-06-12 07:00:00")
    }

    func testShenzhenWeekendJump() throws {
        try checkClock("SZSE", "2026-06-12 07:00:00", .closed,
                       "2026-06-15 01:30:00")
    }

    func testShenzhenSundayUTCIsMondayInChina() throws {
        try checkClock("SZSE", "2026-06-14 16:00:00", .closed,
                       "2026-06-15 01:30:00")
    }

    func testMainlandBeyondCoveredYear() throws {
        try checkClock("SSE", "2027-06-10 01:30:00", .open,
                       "2027-06-10 03:30:00", verified: false)
    }

    func testHongKongOpenWhileShanghaiAtLunch() throws {
        try checkClock("HKEX", "2026-06-10 03:30:00", .open,
                       "2026-06-10 04:00:00")
    }

    func testHongKongHourBreak() throws {
        try checkClock("HKEX", "2026-06-10 04:00:00", .breakTime,
                       "2026-06-10 05:00:00")
    }

    func testHongKongOpeningAfterLunch() throws {
        try checkClock("HKEX", "2026-06-10 05:00:00", .open,
                       "2026-06-10 08:00:00")
    }

    func testHongKongOutlastsShanghai() throws {
        try checkClock("HKEX", "2026-06-10 07:00:00", .open,
                       "2026-06-10 08:00:00")
    }

    func testHongKongClosingBell() throws {
        try checkClock("HKEX", "2026-06-10 08:00:00", .closed,
                       "2026-06-11 01:30:00")
    }

    func testTokyoMidnightUTCOpening() throws {
        try checkClock("TSE", "2026-06-10 00:00:00", .open,
                       "2026-06-10 02:30:00")
    }

    func testTokyoOneHourBreak() throws {
        try checkClock("TSE", "2026-06-10 02:30:00", .breakTime,
                       "2026-06-10 03:30:00")
    }

    func testTokyoSecondSessionStarts() throws {
        try checkClock("TSE", "2026-06-10 03:30:00", .open,
                       "2026-06-10 06:30:00")
    }

    func testTokyoExtendedClosingTime() throws {
        try checkClock("TSE", "2026-06-10 06:00:00", .open,
                       "2026-06-10 06:30:00")
    }

    func testTokyoFridayCloses() throws {
        try checkClock("TSE", "2026-06-12 06:30:00", .closed,
                       "2026-06-15 00:00:00")
    }

    func testSingaporeMorning() throws {
        try checkClock("SGX", "2026-06-10 01:00:00", .open,
                       "2026-06-10 04:00:00")
    }

    func testSingaporeLunch() throws {
        try checkClock("SGX", "2026-06-10 04:00:00", .breakTime,
                       "2026-06-10 05:00:00")
    }

    func testSingaporeAfternoon() throws {
        try checkClock("SGX", "2026-06-10 05:00:00", .open,
                       "2026-06-10 09:00:00")
    }

    // Different offsets and DST dates across venues.
    func testIndiaQuarterHourOpening() throws {
        try checkClock("NSE", "2026-06-10 03:45:00", .open,
                       "2026-06-10 10:00:00")
    }

    func testIndiaCloseSkipsToNextMorning() throws {
        try checkClock("NSE", "2026-06-10 10:00:00", .closed,
                       "2026-06-11 03:45:00")
    }

    func testLondonSpringBeforeEuropeChanges() throws {
        try checkClock("LSE", "2026-03-27 08:00:00", .open,
                       "2026-03-27 16:30:00")
    }

    func testLondonSpringWeekend() throws {
        try checkClock("LSE", "2026-03-27 16:30:00", .closed,
                       "2026-03-30 07:00:00")
    }

    func testLondonSummerOpening() throws {
        try checkClock("LSE", "2026-03-30 07:00:00", .open,
                       "2026-03-30 15:30:00")
    }

    func testLondonAutumnWeekend() throws {
        try checkClock("LSE", "2026-10-23 15:30:00", .closed,
                       "2026-10-26 08:00:00")
    }

    func testLondonWinterWhileUSStillInSummer() throws {
        try checkClock("LSE", "2026-10-26 08:00:00", .open,
                       "2026-10-26 16:30:00")
    }

    func testCanadaSummerSession() throws {
        try checkClock("TSX", "2026-06-10 13:30:00", .open,
                       "2026-06-10 20:00:00")
    }

    func testCanadaWinterSession() throws {
        try checkClock("TSX", "2026-01-21 14:30:00", .open,
                       "2026-01-21 21:00:00")
    }

    func testSydneyWinterSession() throws {
        try checkClock("ASX", "2026-06-10 00:00:00", .open,
                       "2026-06-10 06:00:00")
    }

    func testSydneySummerOpensPreviousUTCDay() throws {
        try checkClock("ASX", "2026-01-20 23:00:00", .open,
                       "2026-01-21 05:00:00")
    }

    func testSaudiFridayWeekend() throws {
        try checkClock("TADAWUL", "2026-06-12 09:00:00", .weekend,
                       "2026-06-14 07:00:00")
    }

    func testSaudiSundayOpening() throws {
        try checkClock("TADAWUL", "2026-06-14 07:00:00", .open,
                       "2026-06-14 12:00:00")
    }
}
