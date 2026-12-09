import XCTest

final class FoundationUITests: XCTestCase {
    @MainActor func testShellNavigationAndPersistence() {
        let app = XCUIApplication()
        app.launchEnvironment["ALPHARANK_TEST_STORE"] = UUID().uuidString
        app.launch()
        if app.buttons["onboardingSkip"].waitForExistence(timeout: 3) { app.buttons["onboardingSkip"].tap() }
        XCTAssertTrue(app.tabBars.buttons["My lists"].waitForExistence(timeout: 10))
        app.buttons["emptyNewList"].tap()
        XCTAssertTrue(app.navigationBars["New list"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["startRanking"].isEnabled)
        app.buttons["Back"].firstMatch.tap()
        app.tabBars.buttons["Profile"].tap()
        let field = app.textFields["Name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        if let text = field.value as? String, !text.isEmpty, text != "Name" { field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: text.count)) }
        field.typeText("Alpha QA\n")
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Dark"].firstMatch.tap()
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Dark settings"
        attachment.lifetime = .keepAlways
        add(attachment)
        app.terminate()
        app.launch()
        app.tabBars.buttons["Profile"].tap()
        XCTAssertEqual(app.textFields["Name"].value as? String, "Alpha QA")
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.buttons["Dark"].firstMatch.isSelected)
        app.buttons["Light"].firstMatch.tap()
        app.buttons["System"].firstMatch.tap()
    }
}
