import XCTest
@testable import AlphaRank

@MainActor final class ProfileActionsTests: XCTestCase {
    func testExperiencePersistedForDuelAndCompletion() async throws {
        let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let repo=DataRepository(root:root); let store=AppStore(repository:repo); await store.load()
        let draft=await store.createDraft(); let id=try XCTUnwrap(draft)
        _=store.updateDraft(id,edit:DraftEdit(title:"Two",emoji:"",category:.food,accent:.red,items:[Item(name:"A",seed:1),Item(name:"B",seed:2)]))
        let started=await store.startRanking(id); XCTAssertTrue(started)
        guard case .ask(let ask)?=store.currentPlan(id) else { return XCTFail("No duel") }
        _=await store.answer(id,top:ask.aId,bottom:ask.bId,winner:ask.aId,decisionMs:250)
        XCTAssertEqual(store.data.profile.xp,60)
        XCTAssertEqual(store.data.profile.streak.count,1)
        XCTAssertEqual(store.favoriteCategory,.food)
        let second=AppStore(repository:repo);await second.load()
        XCTAssertEqual(second.data.profile.xp,60)
        XCTAssertEqual(second.data.profile.streak.count,1)
    }
}
