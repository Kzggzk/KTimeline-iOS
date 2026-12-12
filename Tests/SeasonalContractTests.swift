import Foundation
import XCTest
@testable import KTimeline

final class SeasonalContractTests: XCTestCase {
    func testBrentRegularWinterTradingDateStartsSunday() throws {
        try checkClock("BZ", "2026-01-11 23:00:00", .open, "2026-01-12 23:00:00", verified: false)
    }

    func testBrentRegularSummerTradingDateStartsSunday() throws {
        try checkClock("BZ", "2026-06-14 22:00:00", .open, "2026-06-15 22:00:00", verified: false)
    }

    func testBrentSpringMismatchAdvancesLondonOpening() throws {
        try checkClock("BZ", "2026-03-11 00:00:00", .open, "2026-03-11 22:00:00", verified: false)
    }

    func testBrentAutumnMismatchAdvancesSundayOpening() throws {
        try checkClock("BZ", "2026-10-25 22:00:00", .open, "2026-10-26 22:00:00", verified: false)
    }

    func testBrazilLocalCloseTracksUSDaylightTime() throws {
        try checkClock("B3", "2026-06-10 13:00:00", .open, "2026-06-10 19:55:00", verified: true)
    }

    func testBrazilLocalCloseTracksUSStandardTime() throws {
        try checkClock("B3", "2026-01-21 13:00:00", .open, "2026-01-21 20:55:00", verified: true)
    }

    func testCryptoFuturesBeforeWeekendTradingLaunch() throws {
        let result = MarketClock.snapshot(try venue("CMECRYPTO"), at: try utc("2026-05-16 13:00:00"))
        XCTAssertEqual(result.state, .weekend)
        XCTAssertEqual(result.nextOpen, try utc("2026-05-17 22:00:00"))
    }

    func testCryptoFuturesAfterWeekendTradingLaunch() throws {
        try checkClock("CMECRYPTO", "2026-05-30 13:00:00", .open, "2026-06-01 21:00:00")
    }
}
