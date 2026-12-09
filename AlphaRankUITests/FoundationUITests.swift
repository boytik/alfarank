import XCTest

final class FoundationUITests: XCTestCase {
    @MainActor func testShellNavigationAndPersistence() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["My lists"].waitForExistence(timeout: 10))
        app.buttons["New list"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["New list"].waitForExistence(timeout: 5))
        app.buttons["Before duels"].firstMatch.tap()
        app.buttons["Duel"].firstMatch.tap()
        app.buttons["Alpha reveal"].firstMatch.tap()
        app.buttons["Ranking"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Ranking"].waitForExistence(timeout: 5))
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
