import Foundation
import XCTest
@testable import KTimeline

// All oracle times are UTC, independent of the simulator's clock, language or locale.
// Fixtures below always select the actual catalog and its exchange calendar.
func venue(_ id: String, file: StaticString = #filePath, line: UInt = #line) throws -> Market {
    try XCTUnwrap(Market.all.first { $0.id == id }, "Missing venue \(id)", file: file, line: line)
}

func utc(_ input: String, file: StaticString = #filePath, line: UInt = #line) throws -> Date {
    let iso = input.replacingOccurrences(of: " ", with: "T") + "Z"
    return try XCTUnwrap(ISO8601DateFormatter().date(from: iso), input, file: file, line: line)
}

func checkClock(_ id: String, _ instant: String, _ state: MarketState,
                _ next: String, verified: Bool? = nil, short: Bool? = nil,
                file: StaticString = #filePath, line: UInt = #line) throws {
    let market = try venue(id, file: file, line: line)
    let date = try utc(instant, file: file, line: line)
    let target = try utc(next, file: file, line: line)
    let actual = MarketClock.snapshot(market, at: date)
    let message = "\(id) at \(instant) UTC"
    XCTAssertEqual(actual.state, state, message, file: file, line: line)
    XCTAssertEqual(actual.nextChange, target, message, file: file, line: line)
    XCTAssertEqual(state == .open ? actual.nextClose : actual.nextOpen, target,
                   message, file: file, line: line)
    if let verified {
        XCTAssertEqual(actual.isVerified, verified, message, file: file, line: line)
    }
    if let short {
        XCTAssertEqual(actual.isShortDay, short, message, file: file, line: line)
    }
    // A countdown must expire at the first changed instant, never a rounded minute.
    let last = MarketClock.snapshot(market, at: target.addingTimeInterval(-0.001))
    let first = MarketClock.snapshot(market, at: target)
    XCTAssertEqual(last.state == .open, state == .open, message, file: file, line: line)
    XCTAssertEqual(first.state == .open, state == .open ? false : true, message, file: file, line: line)
}

func checkHoliday(_ id: String, _ dateKey: String,
                  file: StaticString = #filePath, line: UInt = #line) throws {
    let market = try venue(id, file: file, line: line)
    let anchor = try utc(dateKey + " 12:00:00", file: file, line: line)
    let localNoon = anchor.addingTimeInterval(-TimeInterval(market.zone.secondsFromGMT(for: anchor)))
    let window = MarketClock.dayWindow(containing: localNoon, zone: market.zone)
    let message = "\(id) local holiday \(dateKey)"
    XCTAssertEqual(MarketClock.localDateKey(localNoon, zone: market.zone), dateKey,
                   message, file: file, line: line)
    let snapshot = MarketClock.snapshot(market, at: localNoon)
    XCTAssertEqual(snapshot.state, .holiday, message, file: file, line: line)
    XCTAssertFalse(snapshot.isShortDay, message, file: file, line: line)
    XCTAssertTrue(MarketClock.spans(market, from: window.start, to: window.end).isEmpty,
                  message, file: file, line: line)
    let next = try XCTUnwrap(snapshot.nextOpen, file: file, line: line)
    XCTAssertGreaterThanOrEqual(next, window.end, message, file: file, line: line)
}
