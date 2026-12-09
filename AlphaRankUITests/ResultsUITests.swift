import XCTest

final class ResultsUITests: XCTestCase {
    @MainActor private func fresh() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["ALPHARANK_TEST_STORE"] = UUID().uuidString
        app.launch()
        XCTAssertTrue(app.buttons["onboardingSkip"].existsOrWait(timeout: 10))
        app.buttons["onboardingSkip"].tap()
        return app
    }
    @MainActor private func expose(_ element: XCUIElement, app: XCUIApplication, within scroll: XCUIElement? = nil) {
        for _ in 0..<14 {
            if element.exists, element.isHittable {
                let point = element.frame.midY
                if point > app.frame.minY + 60, point < app.frame.maxY - 100 { return }
            }
            if let scroll, scroll.exists { scroll.swipeUp(velocity: .slow) }
            else { app.swipeUp(velocity: .slow) }
        }
        XCTAssertTrue(element.exists && element.isHittable, "Unable to reveal \(element)")
    }
    @MainActor private func capture(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }
    @MainActor private func createFour(_ app: XCUIApplication) {
        let new = app.buttons["emptyNewList"]
        XCTAssertTrue(new.existsOrWait(timeout: 7)); new.tap()
        let title = app.textFields["listTitle"]
        XCTAssertTrue(title.existsOrWait(timeout: 5)); title.tap(); title.typeText("Phase Four")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        let paste = app.buttons["pasteList"]
        expose(paste, app: app, within: app.collectionViews.firstMatch); paste.tap()
        let input = app.textViews["pasteInput"]
        XCTAssertTrue(input.existsOrWait(timeout: 5)); input.tap(); input.typeText("Apple\nBanana\nCherry\nDragonfruit")
        XCTAssertTrue(app.staticTexts["Found 4 items"].existsOrWait(timeout: 5))
        app.buttons["confirmPaste"].tap()
        let start = app.buttons["startRanking"]
        XCTAssertTrue(start.existsOrWait(timeout: 5)); start.tap()
        XCTAssertTrue(app.buttons["startDueling"].existsOrWait(timeout: 5)); app.buttons["startDueling"].tap()
    }
    @MainActor private func finishDuel(_ app: XCUIApplication) {
        let end = Date().addingTimeInterval(30)
        let ready = app.buttons.matching(NSPredicate(format: "identifier == %@ AND enabled == YES", "duelTop")).firstMatch
        while Date() < end {
            if app.navigationBars["Ranking"].exists { return }
            if app.buttons["seeFullRanking"].exists { app.buttons["seeFullRanking"].tap(); continue }
            if ready.exists { ready.tap() } else { Thread.sleep(forTimeInterval: 0.2) }
        }
        XCTFail("Ranking not reached")
    }
    @MainActor private func row(_ index: Int, _ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "rankingRow-\(index)").firstMatch
    }
    @MainActor func testContendersRematchAndShare() {
        let app = fresh()
        createFour(app)
        XCTAssertTrue(app.buttons["duelTop"].existsOrWait(timeout: 8))
        let progress = app.descendants(matching: .any).matching(identifier: "duelProgress").firstMatch
        progress.tap()
        XCTAssertTrue(app.staticTexts["The bracket is still forming"].existsOrWait(timeout: 5))
        capture("Contenders before halfway", app)
        app.buttons["DONE"].tap()
        finishDuel(app)
        let second = row(2, app)
        expose(second, app: app, within: app.collectionViews.firstMatch)
        let orderedNames = ["Apple","Banana","Cherry","Dragonfruit"]
        guard let challenger = orderedNames.first(where: { second.label.contains($0) }) else { return XCTFail("No name in ranked row") }
        second.tap()
        let rematch = app.buttons["runItBack"]
        expose(rematch, app: app, within: app.scrollViews.firstMatch)
        rematch.tap()
        let pick = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "rematchPick-")).firstMatch
        XCTAssertTrue(pick.existsOrWait(timeout: 8))
        capture("Rematch opponent", app)
        pick.tap()
        finishDuel(app)
        let first = row(1, app)
        expose(first, app: app, within: app.collectionViews.firstMatch)
        XCTAssertTrue(first.label.contains(challenger), "The victorious challenger must move to first place")
        capture("After rematch", app)
        app.buttons["shareRanking"].tap()
        let preview = app.descendants(matching: .any).matching(identifier: "sharePreview").firstMatch
        XCTAssertTrue(preview.existsOrWait(timeout: 8))
        capture("Story preview", app)
        for format in ["Post","Square"] {
            let button = app.buttons[format]
            XCTAssertTrue(button.existsOrWait(timeout: 5)); button.tap()
            XCTAssertTrue(preview.existsOrWait(timeout: 8)); capture(format + " preview", app)
        }
        let copy = app.buttons["copyShareText"]
        expose(copy, app: app, within: app.scrollViews.firstMatch)
        copy.tap()
        XCTAssertTrue(app.staticTexts["Text copied"].existsOrWait(timeout: 5))
        let close = app.buttons["closeShare"]
        expose(close, app: app, within: app.scrollViews.firstMatch); close.tap()
        XCTAssertTrue(app.navigationBars["Ranking"].existsOrWait(timeout: 5))
        app.buttons["rankingStats"].tap()
        XCTAssertTrue(app.navigationBars["Statistics"].existsOrWait(timeout: 5))
        capture("Ranking statistics", app)
    }
    @MainActor func testBackupExportDeleteAndImport() {
        let app = fresh()
        let new = app.buttons["emptyNewList"]; XCTAssertTrue(new.existsOrWait(timeout: 7)); new.tap()
        let title = app.textFields["listTitle"]
        XCTAssertTrue(title.existsOrWait(timeout: 5)); title.tap(); let fixture = "Backup " + String(UUID().uuidString.prefix(6)); title.typeText(fixture)
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        app.buttons["Back"].firstMatch.tap()
        app.tabBars.buttons["Settings"].tap()
        let exporter = app.buttons["exportBackup"]
        expose(exporter, app: app, within: app.scrollViews.firstMatch); exporter.tap()
        let save = app.buttons.matching(NSPredicate(format: "label IN %@", ["Save", "Сохранить"])).firstMatch
        XCTAssertTrue(save.existsOrWait(timeout: 12))
        // Give every run a unique local filename, including serial retries.
        // System controls follow the iOS language, not the app's English locale.
        let baseName = "ar-backup-" + String(UUID().uuidString.prefix(8))
        let filename = app.textFields["DOCPicker.filenameTextField"]
        XCTAssertTrue(filename.existsOrWait(timeout: 5))
        filename.tap()
        filename.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 48))
        filename.typeText(baseName)
        filename.typeText("\n")
        capture("Local backup export", app)
        if filename.exists {
            let enabledSave = app.buttons.matching(NSPredicate(format: "label IN %@ AND enabled == YES", ["Save", "Сохранить"])).firstMatch
            XCTAssertTrue(enabledSave.existsOrWait(timeout: 20))
            enabledSave.tap()
        }
        // Wait for the system picker itself to close, rather than the
        // underlying settings navigation bar which is present during export.
        let pickerClosed = XCTNSPredicateExpectation(predicate: NSPredicate(format:"exists == false"), object: filename)
        XCTAssertEqual(XCTWaiter.wait(for: [pickerClosed], timeout: 20), .completed)
        XCTAssertTrue(app.navigationBars["Settings"].existsOrWait(timeout: 10))
        let erase = app.buttons["deleteAllData"]
        expose(erase, app: app, within: app.scrollViews.firstMatch); erase.tap()
        let confirm = app.alerts.textFields.firstMatch
        XCTAssertTrue(confirm.existsOrWait(timeout: 5)); confirm.tap(); confirm.typeText("DELETE")
        let destructive = app.alerts.buttons["Delete all data"]
        XCTAssertTrue(destructive.isEnabled); destructive.tap()
        XCTAssertTrue(app.buttons["onboardingSkip"].existsOrWait(timeout: 10)); app.buttons["onboardingSkip"].tap()
        XCTAssertTrue(app.staticTexts["No lists yet"].existsOrWait(timeout: 7))
        app.tabBars.buttons["Settings"].tap()
        let importer = app.buttons["importBackup"]
        expose(importer, app: app, within: app.scrollViews.firstMatch); importer.tap()
        let file = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", baseName)).firstMatch
        if !file.existsOrWait(timeout: 5) {
            let recents = app.buttons.matching(NSPredicate(format: "label IN %@", ["Recents", "Недавние"])).firstMatch
            if recents.exists { recents.tap() }
            else {
                let location = app.descendants(matching: .any).matching(NSPredicate(format: "label IN %@", ["On My iPhone", "На iPhone"])).firstMatch
                if location.exists { location.tap() }
            }
        }
        XCTAssertTrue(file.existsOrWait(timeout: 10))
        file.tap()
        let replace = app.buttons["Replace all data"].firstMatch
        XCTAssertTrue(replace.existsOrWait(timeout: 10)); capture("Backup import confirmation", app); replace.tap()
        let card = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "listCard-")).firstMatch
        XCTAssertTrue(card.existsOrWait(timeout: 10))
        XCTAssertTrue(card.label.contains(fixture))
    }
}
