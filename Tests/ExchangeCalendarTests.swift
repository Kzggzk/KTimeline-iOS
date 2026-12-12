import Foundation
import XCTest
@testable import KTimeline

final class ExchangeCalendarTests: XCTestCase {
    // Dates in this section are local exchange dates. A closure must remove all bars.
    func testNewYorkNewYear() throws {
        try checkHoliday("NYSE", "2026-01-01")
    }

    func testMartinLutherKingDay() throws {
        try checkHoliday("NYSE", "2026-01-19")
    }

    func testPresidentsDay() throws {
        try checkHoliday("NYSE", "2026-02-16")
    }

    func testNewYorkGoodFriday() throws {
        try checkHoliday("NYSE", "2026-04-03")
    }

    func testMemorialDay() throws {
        try checkHoliday("NYSE", "2026-05-25")
    }

    func testJuneteenth() throws {
        try checkHoliday("NYSE", "2026-06-19")
    }

    func testIndependenceDayObservedFriday() throws {
        try checkHoliday("NYSE", "2026-07-03")
    }

    func testLaborDay() throws {
        try checkHoliday("NYSE", "2026-09-07")
    }

    func testThanksgiving() throws {
        try checkHoliday("NYSE", "2026-11-26")
    }

    func testChristmas() throws {
        try checkHoliday("NYSE", "2026-12-25")
    }

    func testIndependenceDayObservedMonday() throws {
        try checkHoliday("NYSE", "2027-07-05")
    }

    func testChristmasObservedFriday() throws {
        try checkHoliday("NYSE", "2027-12-24")
    }

    func testHongKongNewYear() throws {
        try checkHoliday("HKEX", "2026-02-17")
    }

    func testHongKongChingMingEasterSubstitution() throws {
        try checkHoliday("HKEX", "2026-04-07")
    }

    func testHongKongEstablishmentDay() throws {
        try checkHoliday("HKEX", "2026-07-01")
    }

    func testHongKongChungYeung() throws {
        try checkHoliday("HKEX", "2026-10-19")
    }

    func testHongKongBoxingDaySubstitution() throws {
        try checkHoliday("HKEX", "2027-12-27")
    }

    func testShanghaiSpringFestival() throws {
        try checkHoliday("SSE", "2026-02-23")
    }

    func testShanghaiLabourBreak() throws {
        try checkHoliday("SSE", "2026-05-05")
    }

    func testShenzhenDragonBoat() throws {
        try checkHoliday("SZSE", "2026-06-19")
    }

    func testShanghaiMidAutumn() throws {
        try checkHoliday("SSE", "2026-09-25")
    }

    func testShenzhenGoldenWeek() throws {
        try checkHoliday("SZSE", "2026-10-07")
    }

    func testTokyoFoundationDay() throws {
        try checkHoliday("TSE", "2026-02-11")
    }

    func testTokyoGoldenWeekSubstitute() throws {
        try checkHoliday("TSE", "2026-05-06")
    }

    func testTokyoBridgeHoliday() throws {
        try checkHoliday("TSE", "2026-09-22")
    }

    func testTokyoYearEndClosure() throws {
        try checkHoliday("TSE", "2026-12-31")
    }

    func testTokyoVernalSubstitution() throws {
        try checkHoliday("TSE", "2027-03-22")
    }

    func testLondonEasterMonday() throws {
        try checkHoliday("LSE", "2026-04-06")
    }

    func testLondonSummerBankHoliday() throws {
        try checkHoliday("LSE", "2026-08-31")
    }

    func testLondonSubstituteBoxingDay() throws {
        try checkHoliday("LSE", "2026-12-28")
    }

    func testTorontoVictoriaDay() throws {
        try checkHoliday("TSX", "2026-05-18")
    }

    func testCanadaDay() throws {
        try checkHoliday("TSX", "2026-07-01")
    }

    func testCanadianThanksgiving() throws {
        try checkHoliday("TSX", "2026-10-12")
    }

    func testAustraliaDay() throws {
        try checkHoliday("ASX", "2026-01-26")
    }

    func testSydneyKingsBirthday() throws {
        try checkHoliday("ASX", "2026-06-08")
    }

    func testIndiaRepublicDay() throws {
        try checkHoliday("NSE", "2026-01-26")
    }

    func testGandhiJayanti() throws {
        try checkHoliday("NSE", "2026-10-02")
    }

    func testSingaporeNationalDaySubstitute() throws {
        try checkHoliday("SGX", "2026-08-10")
    }

    func testXetraChristmasEve() throws {
        try checkHoliday("XETRA", "2026-12-24")
    }

    func testParisLabourDay() throws {
        try checkHoliday("PAR", "2026-05-01")
    }

    // UTC instants capture closures spanning weekends, early closes, and exceptional Sundays.
    func testIndependenceDayLongWeekend() throws {
        try checkClock("NYSE", "2026-07-02 20:00:00", .closed,
                       "2026-07-06 13:30:00", verified: true)
    }

    func testThanksgivingReopensFriday() throws {
        try checkClock("NYSE", "2026-11-26 15:00:00", .holiday,
                       "2026-11-27 14:30:00", verified: true)
    }

    func testBlackFridayEarlyClose() throws {
        try checkClock("NYSE", "2026-11-27 14:30:00", .open,
                       "2026-11-27 18:00:00", verified: true, short: true)
    }

    func testBlackFridaySkipsWeekend() throws {
        try checkClock("NYSE", "2026-11-27 18:00:00", .closed,
                       "2026-11-30 14:30:00", verified: true, short: true)
    }

    func testNewYorkChristmasEveHalfDay() throws {
        try checkClock("NYSE", "2026-12-24 17:59:59", .open,
                       "2026-12-24 18:00:00", verified: true, short: true)
    }

    func testNewYorkChristmasEveEnd() throws {
        try checkClock("NYSE", "2026-12-24 18:00:00", .closed,
                       "2026-12-28 14:30:00", verified: true, short: true)
    }

    func testNewYorkNewYearBoundary() throws {
        try checkClock("NYSE", "2026-12-31 21:00:00", .closed,
                       "2027-01-04 14:30:00", verified: true, short: false)
    }

    func testNextYearBlackFriday() throws {
        try checkClock("NYSE", "2027-11-26 15:00:00", .open,
                       "2027-11-26 18:00:00", verified: true, short: true)
    }

    func testHongKongLunarEveHalfDay() throws {
        try checkClock("HKEX", "2026-02-16 03:30:00", .open,
                       "2026-02-16 04:00:00", verified: true, short: true)
    }

    func testHongKongNoAfternoonLunarEve() throws {
        try checkClock("HKEX", "2026-02-16 04:00:00", .closed,
                       "2026-02-20 01:30:00", verified: true, short: true)
    }

    func testHongKongChristmasEveHalfDay() throws {
        try checkClock("HKEX", "2026-12-24 01:30:00", .open,
                       "2026-12-24 04:00:00", verified: true, short: true)
    }

    func testHongKongYearEndEarlyClose() throws {
        try checkClock("HKEX", "2026-12-31 04:00:00", .closed,
                       "2027-01-04 01:30:00", verified: true, short: true)
    }

    func testShanghaiSpringFestivalLongGap() throws {
        try checkClock("SSE", "2026-02-13 07:00:00", .closed,
                       "2026-02-24 01:30:00", verified: true)
    }

    func testNationalDayReopening() throws {
        try checkClock("SZSE", "2026-09-30 07:00:00", .closed,
                       "2026-10-08 01:30:00", verified: true)
    }

    func testTokyoNewYearBoundary() throws {
        try checkClock("TSE", "2026-12-30 06:30:00", .closed,
                       "2027-01-04 00:00:00", verified: true)
    }

    func testLondonChristmasEveHalfDay() throws {
        try checkClock("LSE", "2026-12-24 08:00:00", .open,
                       "2026-12-24 12:30:00", verified: true, short: true)
    }

    func testLondonBoxingDayReopening() throws {
        try checkClock("LSE", "2026-12-24 12:30:00", .closed,
                       "2026-12-29 08:00:00", verified: true, short: true)
    }

    func testCanadaChristmasEveHalfDay() throws {
        try checkClock("TSX", "2026-12-24 14:30:00", .open,
                       "2026-12-24 18:00:00", verified: true, short: true)
    }

    func testSydneyShortChristmasEve() throws {
        try checkClock("ASX", "2026-12-23 23:00:00", .open,
                       "2026-12-24 03:10:00", verified: true, short: true)
    }

    func testSingaporeYearEndHalfDay() throws {
        try checkClock("SGX", "2026-12-31 01:00:00", .open,
                       "2026-12-31 04:00:00", verified: true, short: true)
    }

    func testIndiaSpecialBudgetSunday() throws {
        try checkClock("NSE", "2026-02-01 03:45:00", .open,
                       "2026-02-01 10:00:00", verified: true, short: false)
    }

    func testIndiaSpecialMuhuratSunday() throws {
        try checkClock("NSE", "2026-11-08 08:50:00", .open,
                       "2026-11-08 10:00:00", verified: true, short: true)
    }

    func testIndiaMuhuratDoesNotOpenAtNormalHour() throws {
        try checkClock("NSE", "2026-11-08 03:45:00", .closed,
                       "2026-11-08 08:50:00", verified: true, short: true)
    }

    func testXetraYearEndShortSession() throws {
        try checkClock("XETRA", "2026-12-30 10:00:00", .open,
                       "2026-12-30 13:00:00", verified: true, short: true)
    }
}
