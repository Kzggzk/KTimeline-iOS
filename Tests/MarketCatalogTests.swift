import Foundation
import XCTest
@testable import KTimeline

final class MarketCatalogTests: XCTestCase {
    func testReferenceCatalogHasEveryTimelineRow() {
        let ids = """
        NYSE TSX B3 LSE PAR XETRA SIX JSE DFM TADAWUL NSE SSE SZSE HKEX SGX TSE KRX ASX NZX
        BTC ETH SPOT CMECRYPTO GC SI HG CL NG BZ GRAINS LME SHFE DCE CZCE INE DGCX MCX TOCOM
        """.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        XCTAssertEqual(Set(Market.all.map(\.id)), Set(ids))
        XCTAssertEqual(Market.all.count, ids.count)
    }

    func testValidExchangeWeekdaysForAllVenues() {
        for market in Market.all {
            XCTAssertFalse(market.weekdays.isEmpty, market.id)
            XCTAssertTrue(market.weekdays.isSubset(of: Set(1...7)), market.id)
        }
    }

    func testChartAndClockAgreeAcrossTheTradingWeek() throws {
        let start = try utc("2026-06-08 00:00:00")
        let end = try utc("2026-06-15 00:00:00")
        for market in Market.all {
            let spans = MarketClock.spans(market, from: start, to: end)
            XCTAssertFalse(spans.isEmpty, market.id)
            for value in stride(from: 0, to: 168, by: 3) {
                let instant = start.addingTimeInterval(Double(value * 3600))
                let painted = spans.contains { $0.start <= instant && instant < $0.end }
                let clock = MarketClock.snapshot(market, at: instant)
                XCTAssertEqual(clock.state == .open, painted, "\(market.id) at \(instant)")
            }
        }
    }

    func testContinuousMarketsNeverGenerateACountdown() throws {
        let instant = try utc("2026-06-13 08:00:00")
        let continuous = Market.all.filter(\.isContinuous)
        XCTAssertEqual(Set(continuous.map(\.id)), ["BTC", "ETH", "SPOT"])
        for market in continuous {
            let snapshot = MarketClock.snapshot(market, at: instant)
            XCTAssertTrue(snapshot.isVerified, market.id)
            XCTAssertNil(snapshot.nextChange, market.id)
        }
    }

    func testScheduledVenuesCountDownToRealStateTransitions() throws {
        let times = try ["2026-02-13 20:00:00", "2026-03-08 06:59:59",
                         "2026-10-01 05:10:00", "2026-12-25 11:59:59"].map { try utc($0) }
        for market in Market.all where market.isContinuous == false {
            for instant in times {
                let snapshot = MarketClock.snapshot(market, at: instant)
                let target = try XCTUnwrap(snapshot.nextChange, "\(market.id) at \(instant)")
                XCTAssertGreaterThan(target, instant)
                let changed = MarketClock.snapshot(market, at: target)
                XCTAssertNotEqual(snapshot.state == .open, changed.state == .open, market.id)
            }
        }
    }

    func testYearOfTradingSpansHasNoInvertedOrOverlappingBars() throws {
        let begin = try utc("2026-01-01 00:00:00")
        let end = try utc("2027-01-01 00:00:00")
        for market in Market.all {
            let bars = MarketClock.spans(market, from: begin, to: end)
            XCTAssertFalse(bars.isEmpty, market.id)
            var previous: Date?
            for span in bars {
                XCTAssertGreaterThan(span.end, span.start, market.id)
                XCTAssertLessThan(span.start, end, market.id)
                XCTAssertGreaterThan(span.end, begin, market.id)
                if let previous {
                    XCTAssertGreaterThanOrEqual(span.start, previous, market.id)
                }
                previous = span.end
            }
        }
    }

    func testEuronextProvisionalHoursNotLabelledVerified() throws {
        let result = MarketClock.snapshot(try venue("PAR"), at: try utc("2026-12-24 09:30:00"))
        XCTAssertFalse(result.isVerified)
        XCTAssertTrue(result.isShortDay)
        XCTAssertEqual(result.state, .unknown)
        XCTAssertNil(result.nextChange)
    }

    func testUnpublishedRegularScheduleRetainsEstimatedBoundary() throws {
        let estimate = MarketClock.snapshot(try venue("PAR"), at: try utc("2028-01-11 09:30:00"))
        XCTAssertFalse(estimate.isVerified)
        XCTAssertFalse(estimate.isShortDay)
        XCTAssertEqual(estimate.state, .open)
        XCTAssertEqual(estimate.nextChange, try utc("2028-01-11 16:30:00"))
    }

    func testKnownHolidayInOtherwiseUnpublishedYearCannotImplyCoverage() throws {
        let result = MarketClock.snapshot(try venue("NSE"), at: try utc("2027-01-26 05:30:00"))
        XCTAssertFalse(result.isVerified)
    }

    func testUSCoverageDoesNotLeakIntoNextYear() throws {
        let result = MarketClock.snapshot(try venue("NYSE"), at: try utc("2027-12-31 22:00:00"))
        XCTAssertTrue(result.isVerified)
        XCTAssertEqual(result.nextOpen, try utc("2028-01-03 14:30:00"))
        let beyond = MarketClock.snapshot(try venue("NYSE"), at: try utc("2028-12-29 22:00:00"))
        XCTAssertFalse(beyond.isVerified)
    }

    func testChinaFuturesHolidayEveDoesNotHaveANightSession() throws {
        let result = MarketClock.snapshot(try venue("SHFE"), at: try utc("2026-09-30 13:30:00"))
        XCTAssertEqual(result.state, .closed)
        XCTAssertEqual(result.nextOpen, try utc("2026-10-08 01:00:00"))
        XCTAssertTrue(result.isShortDay)
    }

    func testNewZealandMatariki() throws {
        try checkHoliday("NZX", "2026-07-10")
    }

    func testKoreaElectionClosure() throws {
        try checkHoliday("KRX", "2026-06-03")
    }

    func testKoreaCollegeExamLateStart() throws {
        try checkClock("KRX", "2026-11-19 00:59:59", .closed,
                       "2026-11-19 01:00:00", verified: true, short: false)
    }

    func testKoreaCollegeExamAlsoShiftsClosingBell() throws {
        try checkClock("KRX", "2026-11-19 06:30:00", .open,
                       "2026-11-19 07:30:00", verified: true, short: false)
    }

    func testSouthAfricaYouthDay() throws {
        try checkHoliday("JSE", "2026-06-16")
    }

    func testSwissAscensionDay() throws {
        try checkHoliday("SIX", "2026-05-14")
    }

    func testDubaiNationalDay() throws {
        try checkHoliday("DFM", "2026-12-02")
    }

    func testSaudiFoundationDayIsTradingSundayClosure() throws {
        try checkHoliday("TADAWUL", "2026-02-22")
    }

    func testBrazilCarnival() throws {
        try checkHoliday("B3", "2026-02-17")
    }

    func testBrazilDelayedAshWednesdayOpening() throws {
        try checkClock("B3", "2026-02-18 15:59:59", .closed,
                       "2026-02-18 16:00:00", verified: true, short: true)
    }
}
