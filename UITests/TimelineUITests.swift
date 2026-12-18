import CoreGraphics
import Foundation
import XCTest

final class TimelineUITests: XCTestCase {
    @MainActor
    func testChineseLight() throws { try record(language: "zh", theme: "light") }

    @MainActor
    func testChineseDark() throws { try record(language: "zh", theme: "dark") }

    @MainActor
    func testEnglishLight() throws { try record(language: "en", theme: "light") }

    @MainActor
    func testEnglishDark() throws { try record(language: "en", theme: "dark") }

    @MainActor
    private func record(language: String, theme: String) throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = [
            "-kt-testing", "-kt-language", language, "-kt-theme", theme
        ]
        app.launch()
        defer { app.terminate() }
        let zh = language == "zh"
        let prefix = "KT-\(language)-\(theme)"
        let markets = app.buttons["section.0"].firstMatch
        let agenda = app.buttons["section.1"].firstMatch
        let fx = app.buttons["section.2"].firstMatch
        let nyse = app.buttons["market.NYSE"].firstMatch
        let close = app.buttons["detail.close"].firstMatch
        let favorite = app.buttons["detail.favorite"].firstMatch

        try visible(markets, in: app)
        try visible(nyse, in: app)
        capture("\(prefix)-01-home")

        nyse.tap()
        try visible(close, in: app)
        try visible(favorite, in: app)
        XCTAssertFalse(close.frame.intersects(favorite.frame))
        let canAdd = zh ? "收藏" : "Add to favorites"
        let canRemove = zh ? "取消收藏" : "Remove from favorites"
        if favorite.label == canRemove {
            favorite.tap()
            try waitFor("cleared NYSE favorite") { favorite.label == canAdd }
        }
        XCTAssertEqual(favorite.label, canAdd)
        capture("\(prefix)-02-detail")
        let changes = app.buttons["detail.changes"].firstMatch
        try visible(changes, in: app)
        changes.tap()
        let done = app.buttons["changes.done"].firstMatch
        try visible(done, in: app)
        let converted = app.descendants(matching: .any)["changes.display.2026-12-24"].firstMatch
        try visible(converted, in: app, control: false)
        XCTAssertTrue(converted.label.contains("2026-12-25"))
        XCTAssertTrue(converted.label.contains("02:00"))
        capture("\(prefix)-08-holidays")
        let opens = app.buttons["changes.open.2026-12-24"].firstMatch
        let closes = app.buttons["changes.close.2026-12-24"].firstMatch
        try visible(opens, in: app)
        try visible(closes, in: app)
        XCTAssertFalse(opens.frame.intersects(closes.frame))
        opens.tap()
        try waitFor("Beijing opening on the same day") {
            converted.label.contains("2026-12-24") && converted.label.contains("22:30")
        }
        capture("\(prefix)-09-opening")
        closes.tap()
        try waitFor("Beijing closing on the next day") {
            converted.label.contains("2026-12-25") && converted.label.contains("02:00")
        }
        done.tap()
        try waitFor("dismiss calendar") { done.exists == false }
        try visible(favorite, in: app)
        favorite.tap()
        try waitFor("saved NYSE favorite") { favorite.label == canRemove }
        try visible(close, in: app)
        close.tap()
        try waitFor("detail dismissal") { close.exists == false }
        try visible(nyse, in: app)

        let paris = app.buttons["market.PAR"].firstMatch
        try visible(paris, in: app)
        paris.tap()
        try visible(changes, in: app)
        changes.tap()
        try visible(done, in: app)
        let pending = app.staticTexts["changes.pending.2026-12-24"].firstMatch
        try visible(pending, in: app, control: false)
        XCTAssertFalse(converted.exists)
        capture("\(prefix)-10-pending")
        done.tap()
        try waitFor("dismiss pending calendar") { done.exists == false }
        try visible(close, in: app)
        close.tap()
        try waitFor("Paris detail dismissal") { close.exists == false }

        for (group, symbol, page) in [
            ("digital", "BTC", "03-digital"),
            ("futures", "GC", "04-futures"),
            ("starred", "NYSE", "05-starred")
        ] {
            try selectFilter(group, in: app)
            try visible(app.buttons["market.\(symbol)"].firstMatch, in: app)
            capture("\(prefix)-\(page)")
            if group == "futures" { try checkNights(app, prefix: prefix) }
        }

        try visible(agenda, in: app)
        agenda.tap()
        try waitFor("agenda tab activation") { agenda.isSelected }
        try visible(app.descendants(matching: .any)["agenda.root"].firstMatch, in: app, control: false)
        capture("\(prefix)-06-agenda")

        try visible(fx, in: app)
        fx.tap()
        try waitFor("FX tab activation") { fx.isSelected }
        let fxPage = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier IN %@", ["fx.root", "fx.page"] as NSArray)).firstMatch
        try visible(fxPage, in: app, control: false)
        capture("\(prefix)-07-fx")
    }

    @MainActor
    private func checkNights(_ app: XCUIApplication, prefix: String) throws {
        let button = app.buttons["futures.nights"].firstMatch
        try visible(button, in: app)
        button.tap()
        let done = app.buttons["nights.done"].firstMatch
        try visible(done, in: app)
        let ny = app.buttons["nights.America/New_York"].firstMatch
        let bj = app.buttons["nights.Asia/Shanghai"].firstMatch
        try visible(ny, in: app)
        try visible(bj, in: app)
        XCTAssertFalse(ny.frame.intersects(bj.frame))
        let first = app.descendants(matching: .any)["nights.reopen.2026-12-31"].firstMatch
        try visible(first, in: app, control: false)
        XCTAssertTrue(first.label.contains("2027-01-04") && first.label.contains("09:00"))
        capture("\(prefix)-11-beijing")
        XCTAssertTrue(bj.isSelected)
        ny.tap()
        try waitFor("reopening on the previous day in New York") {
            ny.isSelected && first.label.contains("2027-01-03") && first.label.contains("20:00")
        }
        let night = app.descendants(matching: .any)["nights.night.2026-12-31"].firstMatch
        try visible(night, in: app, control: false)
        XCTAssertTrue(night.label.contains("2027-01-04") && night.label.contains("08:00"))
        capture("\(prefix)-12-newyork")
        try visible(bj, in: app)
        XCTAssertFalse(bj.isSelected)
        bj.tap()
        try waitFor("return to exchange local time") {
            bj.isSelected && first.label.contains("2027-01-04") && first.label.contains("09:00")
                && night.label.contains("21:00")
        }
        XCTAssertFalse(ny.isSelected)
        done.tap()
        try waitFor("night calendar closed") { done.exists == false }
    }

    @MainActor
    private func selectFilter(_ group: String, in app: XCUIApplication) throws {
        let filter = app.buttons["filter.\(group)"].firstMatch
        try visible(filter, in: app)
        filter.tap()
        try waitFor("selected \(group) filter") { filter.isSelected }
    }

    /// Require the frame to settle before recording, including after sheet transitions.
    @MainActor
    private func visible(_ element: XCUIElement, in app: XCUIApplication, control: Bool = true) throws {
        guard element.waitForExistence(timeout: 12) else {
            throw VerificationIssue(reason: "Missing element: \(element)")
        }
        var previous: CGRect?
        try waitFor("visible, stable frame for \(element.identifier)") {
            guard element.exists else { return false }
            let frame = element.frame
            let viewport = app.frame.insetBy(dx: -1, dy: -1)
            guard frame.isEmpty == false, viewport.intersects(frame) else { return false }
            if control {
                guard element.isEnabled, element.isHittable, viewport.contains(frame) else { return false }
            }
            defer { previous = frame }
            return previous == frame
        }
    }

    @MainActor
    private func waitFor(_ description: String, condition: () -> Bool) throws {
        let clock = ContinuousClock()
        let cutoff = clock.now.advanced(by: .seconds(8))
        repeat {
            if condition() { return }
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.08))
        } while clock.now < cutoff
        throw VerificationIssue(reason: "Timed out waiting for \(description)")
    }

    @MainActor
    private func capture(_ name: String) {
        let png = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
        attachment.name = name + ".png"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private struct VerificationIssue: Error, CustomStringConvertible {
        let reason: String
        var description: String { reason }
    }
}
