import XCTest

final class CoreRankingUITests:XCTestCase {
    @MainActor private func wait(_ message:String,timeout:TimeInterval=8,until condition:()->Bool)->Bool {
        let end=Date().addingTimeInterval(timeout)
        repeat {
            if condition() { return true }
            Thread.sleep(forTimeInterval:0.2)
        } while Date()<end
        XCTFail(message)
        return false
    }
    @MainActor private func reveal(_ element:XCUIElement,in app:XCUIApplication) {
        // UICollectionView may report off-screen cells as hittable even
        // when a custom safe-area footer actually covers their hit point.
        for _ in 0..<12 {
            if element.exists && element.isHittable {
                let frame=element.frame
                let start=app.buttons["startRanking"],add=app.buttons["addItems"]
                let footer=start.exists ? start.frame.minY-64 : add.exists ? add.frame.minY-16 : app.frame.maxY-16
                let navigation=app.navigationBars.firstMatch
                if frame.midY<footer && (!navigation.exists || frame.midY>navigation.frame.maxY) { return }
            }
            if app.collectionViews.firstMatch.exists { app.collectionViews.firstMatch.swipeUp(velocity:.slow) }
            else { app.swipeUp(velocity:.slow) }
        }
        XCTAssertTrue(element.exists && element.isHittable,"Element not reachable: \(element)")
    }
    @MainActor private func capture(_ name:String,_ app:XCUIApplication) {
        let attachment=XCTAttachment(screenshot:app.screenshot())
        attachment.name=name;attachment.lifetime = .keepAlways;add(attachment)
    }
    @MainActor private func firstCard(_ app:XCUIApplication)->XCUIElement {
        app.buttons.matching(NSPredicate(format:"identifier BEGINSWITH %@","listCard-")).firstMatch
    }
    @MainActor private func readyOrDone(_ app:XCUIApplication)->Bool {
        wait("Next duel or ranking did not appear") {
            if app.buttons["seeFullRanking"].exists {
                capture("Alpha reveal", app)
                app.buttons["seeFullRanking"].tap()
                return app.navigationBars["Ranking"].exists
            }
            return app.navigationBars["Ranking"].exists || app.buttons.matching(NSPredicate(format:"identifier == %@ AND enabled == YES","duelTop")).firstMatch.exists
        }
    }
    @MainActor private func rankRow(_ position:Int,_ app:XCUIApplication)->XCUIElement {
        app.descendants(matching:.any).matching(identifier:"rankingRow-\(position)").firstMatch
    }
    @MainActor func testCoreRankingResumeReorderAndInsertion() throws {
        let app=XCUIApplication()
        app.launchEnvironment["ALPHARANK_TEST_STORE"]=UUID().uuidString
        app.launch()
        if app.buttons["onboardingSkip"].waitForExistence(timeout: 3) { app.buttons["onboardingSkip"].tap() }
        XCTAssertTrue(app.buttons["emptyNewList"].waitForExistence(timeout:10))
        capture("01 empty library",app)
        app.buttons["emptyNewList"].tap()
        let title=app.textFields["listTitle"]
        XCTAssertTrue(title.waitForExistence(timeout:5))
        title.tap();title.typeText("Eight favorites")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() }
        let names=["Pizza","Sushi","Burger","Tacos","Pasta","Curry","Ramen","Salad"]
        XCTAssertFalse(app.buttons["startRanking"].isEnabled)
        for (index,name) in names.enumerated() {
            let add=app.buttons["addItem"]
            reveal(add,in:app)
            add.tap()
            let field=app.textFields["itemName-\(index)"]
            if !field.waitForExistence(timeout:2) {
                reveal(add,in:app)
                add.tap()
            }
            XCTAssertTrue(field.waitForExistence(timeout:5))
            if !field.isHittable { reveal(field,in:app) }
            field.tap();field.typeText(name+"\n")
            if index==0 { XCTAssertFalse(app.buttons["startRanking"].isEnabled) }
        }
        capture("02 list editor",app)
        XCTAssertTrue(app.buttons["startRanking"].isEnabled)
        app.buttons["startRanking"].tap()
        XCTAssertTrue(app.buttons["startDueling"].waitForExistence(timeout:5))
        capture("03 pre-duel",app)
        app.buttons["startDueling"].tap()
        guard readyOrDone(app) else { return }
        capture("04 duel",app)
        let top=app.buttons["duelTop"],bottom=app.buttons["duelBottom"]
        var answered=0
        for _ in 0..<3 {
            guard readyOrDone(app) else { return }
            top.tap();answered+=1
        }
        guard readyOrDone(app) else { return }
        let pair=Set([top.label,bottom.label])
        XCTAssertEqual(pair.count,2)
        app.terminate();app.launch()
        let card=firstCard(app)
        XCTAssertTrue(card.waitForExistence(timeout:10))
        card.tap()
        XCTAssertTrue(app.buttons["continueDueling"].waitForExistence(timeout:5))
        app.buttons["continueDueling"].tap()
        guard readyOrDone(app) else { return }
        XCTAssertEqual(Set([top.label,bottom.label]),pair,"The same unanswered pair must be restored")
        // An undo repeats exactly the preceding pair, then the log progresses normally.
        app.buttons["duelUndo"].tap();answered-=1
        guard readyOrDone(app) else { return }
        while answered<17 && !app.navigationBars["Ranking"].exists {
            guard readyOrDone(app) else { return }
            if app.navigationBars["Ranking"].exists { break }
            top.tap();answered+=1
        }
        guard readyOrDone(app) else { return }
        XCTAssertTrue(app.navigationBars["Ranking"].waitForExistence(timeout:8))
        XCTAssertTrue((12...17).contains(answered))
        let summary=app.staticTexts["rankingSummary"]
        XCTAssertTrue(summary.waitForExistence(timeout:5))
        XCTAssertTrue(summary.label.contains("8 items"))
        XCTAssertTrue(summary.label.contains("\(answered) duels"))
        capture("05 ranking",app)
        reveal(rankRow(1,app),in:app)
        let originalFirst=rankRow(1,app).label
        XCTAssertTrue(originalFirst.contains("tier S"))
        for position in 1...8 {
            let row=rankRow(position,app)
            reveal(row,in:app)
            XCTAssertTrue(row.label.contains("Number \(position),"))
            let tier=["S","A","B","C"][(position-1)/2]
            XCTAssertTrue(row.label.hasSuffix("tier "+tier),row.label)
        }
        app.terminate();app.launch()
        XCTAssertTrue(firstCard(app).waitForExistence(timeout:10))
        firstCard(app).tap()
        XCTAssertTrue(app.navigationBars["Ranking"].waitForExistence(timeout:5))
        reveal(rankRow(1,app),in:app)
        XCTAssertEqual(rankRow(1,app).label, originalFirst)
        app.buttons["rankActions-1"].tap()
        app.buttons["Move down"].tap()
        XCTAssertTrue(app.buttons["resetOrder"].waitForExistence(timeout:5))
        reveal(rankRow(1,app),in:app)
        let changed=rankRow(1,app).label
        XCTAssertNotEqual(changed,originalFirst)
        app.terminate();app.launch()
        XCTAssertTrue(firstCard(app).waitForExistence(timeout:10))
        firstCard(app).tap()
        XCTAssertTrue(app.buttons["resetOrder"].waitForExistence(timeout:5))
        reveal(rankRow(1,app),in:app)
        XCTAssertEqual(rankRow(1,app).label,changed)
        app.buttons["addItems"].tap()
        XCTAssertTrue(app.buttons["Cancel"].waitForExistence(timeout:5))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["resetOrder"].exists)
        app.buttons["resetOrder"].tap()
        XCTAssertTrue(wait("Reset order did not restore first rank"){rankRow(1,app).label==originalFirst})
        app.buttons["addItems"].tap()
        let input=app.textFields["Item name"].firstMatch
        XCTAssertTrue(input.waitForExistence(timeout:5))
        input.tap();input.typeText("Ice cream\n")
        app.buttons["startInsertion"].tap()
        guard readyOrDone(app) else { return }
        var insertedAnswers=0
        while insertedAnswers<4 && !app.navigationBars["Ranking"].exists {
            guard readyOrDone(app) else { return }
            if app.navigationBars["Ranking"].exists { break }
            top.tap();insertedAnswers+=1
        }
        XCTAssertTrue(app.navigationBars["Ranking"].waitForExistence(timeout:8))
        XCTAssertLessThanOrEqual(insertedAnswers,4)
        XCTAssertTrue(summary.label.contains("9 items"))
        capture("06 inserted result",app)
    }
}
