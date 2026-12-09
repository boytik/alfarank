import XCTest
@testable import AlphaRank

@MainActor final class AchievementActionsTests: XCTestCase {
    func testAwardsAtomicallyAndNeverTwice() async throws {
        let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let repo=DataRepository(root:root); let store=AppStore(repository:repo); await store.load()
        let draft=await store.createDraft(); let id=try XCTUnwrap(draft)
        _=store.updateDraft(id,edit:DraftEdit(title:"Two",emoji:"",category:.food,accent:.red,items:[Item(name:"A",seed:1),Item(name:"B",seed:2)]))
        let started=await store.startRanking(id); XCTAssertTrue(started)
        guard case .ask(let ask)?=store.currentPlan(id) else { return XCTFail("No duel") }
        _=await store.answer(id,top:ask.aId,bottom:ask.bId,winner:ask.aId,decisionMs:250)
        XCTAssertNotNil(store.data.profile.achievements["first_duel"])
        XCTAssertNotNil(store.data.profile.achievements["first_alpha"])
        XCTAssertNotNil(store.data.profile.achievements["no_regrets"])
        let saved=store.data.profile.achievements
        let second=AppStore(repository:repo); await second.load()
        XCTAssertEqual(second.data.profile.achievements,saved)
        var candidate=second.data
        XCTAssertTrue(second.unlockAchievements(&candidate).isEmpty)
        XCTAssertEqual(candidate.profile.achievements,saved)
    }
}
