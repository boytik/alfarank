import XCTest

final class OnboardingContentUITests: XCTestCase {
    @MainActor private func freshApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["ALPHARANK_TEST_STORE"] = UUID().uuidString
        app.launch()
        XCTAssertTrue(app.buttons["onboardingSkip"].waitForExistence(timeout: 10))
        return app
    }
    @MainActor private func tap(_ element: XCUIElement, timeout: TimeInterval = 5) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout))
        element.tap()
    }
    @MainActor private func capture(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }
    @MainActor private func trial(_ app: XCUIApplication) {
        for index in 1...3 { tap(app.buttons["trial-\(index)"]) }
        XCTAssertTrue(app.staticTexts["Your Alpha"].waitForExistence(timeout: 5))
    }
    @MainActor private func advance(_ app: XCUIApplication, to step: Int) {
        if step >= 1 { tap(app.buttons["tryDuel"]) }
        if step >= 2 { trial(app); tap(app.buttons["makeMyList"]) }
        if step >= 3 { tap(app.buttons["onboardingContinue"]) }
        if step >= 4 { XCTAssertTrue(app.staticTexts["What are you into?"].waitForExistence(timeout: 5)); tap(app.buttons["onboardingContinue"]) }
    }
    @MainActor func testOnboardingFirstRealDuel() {
        let start = Date()
        let app = freshApp()
        capture("O1 welcome", app)
        tap(app.buttons["tryDuel"])
        capture("O2 trial", app)
        trial(app)
        capture("O2 alpha", app)
        tap(app.buttons["makeMyList"])
        XCTAssertTrue(app.staticTexts["How it works"].waitForExistence(timeout: 5))
        capture("O3 explanation", app)
        tap(app.buttons["onboardingContinue"])
        XCTAssertTrue(app.staticTexts["What are you into?"].waitForExistence(timeout: 5))
        capture("O4 interests", app)
        tap(app.buttons["onboardingContinue"])
        XCTAssertTrue(app.staticTexts["Pizza Toppings"].waitForExistence(timeout: 5))
        capture("O5 recommendation", app)
        tap(app.buttons["rankRecommended"])
        XCTAssertTrue(app.navigationBars["Before duels"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["12 items · up to 33 duels"].exists)
        tap(app.buttons["startDueling"])
        XCTAssertTrue(app.buttons["duelTop"].waitForExistence(timeout: 8))
        let elapsed = Date().timeIntervalSince(start)
        print("First real duel elapsed: \(elapsed) seconds")
        XCTAssertLessThan(elapsed, 60)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "duelProgress").firstMatch.value as? String, "0%")
        app.terminate(); app.launch()
        XCTAssertTrue(app.navigationBars["My lists"].waitForExistence(timeout: 8))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "listCard-")).count, 1)
        XCTAssertFalse(app.buttons["onboardingSkip"].exists)
    }
    @MainActor func testResumeOnboardingAndSkipRemainingSteps() {
        for step in 1...4 {
            let app = freshApp()
            advance(app, to: step)
            if step == 2 {
                app.terminate(); app.launch()
                XCTAssertTrue(app.staticTexts["How it works"].waitForExistence(timeout: 8))
            }
            tap(app.buttons["onboardingSkip"])
            XCTAssertTrue(app.buttons["browseTemplates"].waitForExistence(timeout: 8))
            XCTAssertTrue(app.staticTexts["No lists yet"].exists)
            XCTAssertFalse(app.buttons["onboardingSkip"].exists)
            app.terminate()
        }
    }
    @MainActor func testSkipTemplateAndPaste() {
        let app = freshApp()
        tap(app.buttons["onboardingSkip"])
        tap(app.buttons["browseTemplates"])
        XCTAssertTrue(app.navigationBars["Templates"].waitForExistence(timeout: 5))
        capture("Templates", app)
        tap(app.buttons["useTemplate-pizza-toppings"])
        XCTAssertTrue(app.navigationBars["Edit list"].waitForExistence(timeout: 5))
        let paste = app.buttons["pasteList"], start = app.buttons["startRanking"]
        let collection = app.collectionViews.firstMatch
        for _ in 0..<12 {
            if paste.exists, paste.isHittable, paste.frame.midY < start.frame.minY - 32 { break }
            collection.swipeUp(velocity: .slow)
        }
        tap(paste)
        let editor = app.textViews["pasteInput"]
        tap(editor)
        editor.typeText("Pepperoni\nPesto\nPesto\nHot honey")
        XCTAssertTrue(app.staticTexts["Found 2 items"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["2 duplicates skipped"].exists)
        capture("Paste preview", app)
        tap(app.buttons["confirmPaste"])
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["14 items · up to 41 duels"].exists)
        tap(start)
        XCTAssertTrue(app.staticTexts["14 items · up to 41 duels"].waitForExistence(timeout: 5))
        tap(app.buttons["startDueling"])
        XCTAssertTrue(app.buttons["duelTop"].waitForExistence(timeout: 8))
    }
}
