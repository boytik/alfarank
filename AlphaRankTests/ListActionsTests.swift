import XCTest
@testable import AlphaRank

@MainActor
final class ListActionsTests: XCTestCase {
    private func repository() -> (DataRepository, URL) {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        return (DataRepository(root: root),root)
    }
    func testSnapshotFiltersVoidedAndUnknowns() {
        var list = RankList(title:"Test",emoji:"",category:.other,status:.ranking,items:[
            Item(id:"a",name:"A",seed:2),Item(id:"b",name:"B",seed:1),Item(id:"c",name:"C",seed:3,unranked:true)
        ],order:["a","b","c"],phase:.insert,pending:["a"],above:"c")
        let first = Duel(aId:"a",bId:"b",winnerId:"a",decisionMs:1,mode:.classic,kind:.insert,round:0)
        var voided = first; voided.voided = true
        let unknown = Duel(aId:"a",bId:"c",winnerId:"a",decisionMs:1,mode:.classic,kind:.rank,round:1)
        list.duels = [first,voided,unknown]
        let snap = snapshot(list)
        XCTAssertEqual(snap.seedOrder,["b","a"])
        XCTAssertEqual(snap.order,["b"])
        XCTAssertEqual(snap.pending,["a"])
        XCTAssertNil(snap.above)
        XCTAssertEqual(snap.duels,[first])
    }
    func testDraftNormalizationAndAtomicRanking() async throws {
        let (repo,root) = repository()
        defer { try? FileManager.default.removeItem(at:root) }
        let store = AppStore(repository:repo)
        await store.load()
        let idValue = await store.createDraft()
        let id = try XCTUnwrap(idValue)
        let edit = DraftEdit(title:" ",emoji:"🍕",category:.food,accent:.blue,items:[
            Item(id:"a",name:" Pizza ",seed:9),Item(id:"b",name:"pizza",seed:3),Item(id:"c",name:"Sushi",seed:2),Item(id:"d",name:"  ",seed:1)
        ])
        XCTAssertEqual(store.updateDraft(id,edit:edit)?.duplicatesSkipped,1)
        XCTAssertEqual(store.list(id)?.title,"Untitled list")
        XCTAssertEqual(store.list(id)?.items.map(\.seed),[1,2])
        let started = await store.startRanking(id)
        XCTAssertTrue(started)
        guard case let .ask(ask)? = store.currentPlan(id) else { return XCTFail("Expected pair") }
        XCTAssertFalse(ask.allowTie)
        let invalid = await store.answer(id,top:ask.aId,bottom:ask.bId,winner:nil,decisionMs:1)
        XCTAssertNil(invalid)
        let result = await store.answer(id,top:ask.bId,bottom:ask.aId,winner:ask.bId,decisionMs:100)
        XCTAssertEqual(result,.done(Done(order:[ask.bId,ask.aId])))
        let persisted = try await repo.load()
        XCTAssertEqual(persisted,store.data)
        XCTAssertEqual(store.list(id)?.status,.done)
        XCTAssertEqual(store.list(id)?.duels.first?.aId,ask.bId)
    }
    func testResumeUndoAndDelete() async throws {
        let (repo,root) = repository()
        defer { try? FileManager.default.removeItem(at:root) }
        let store = AppStore(repository:repo); await store.load()
        let idValue = await store.createDraft()
        let id = try XCTUnwrap(idValue)
        _ = store.updateDraft(id,edit:DraftEdit(title:"Four",emoji:"",category:.other,accent:.red,
            items:(1...4).map { Item(id:"i\($0)",name:"Item \($0)",seed:$0) }))
        let started = await store.startRanking(id); XCTAssertTrue(started)
        guard case let .ask(first)? = store.currentPlan(id) else { return XCTFail("Expected pair") }
        _ = await store.answer(id,top:first.aId,bottom:first.bId,winner:nil,decisionMs:10)
        let next = store.currentPlan(id)
        let restored = AppStore(repository:repo); await restored.load()
        XCTAssertEqual(restored.currentPlan(id),next)
        let undo = await restored.undo(id); XCTAssertTrue(undo)
        XCTAssertEqual(restored.currentPlan(id),.ask(first))
        XCTAssertEqual(restored.data.profile.totals.undos,1)
        let removed = await restored.deleteList(id); XCTAssertTrue(removed)
        let persisted = try await repo.load()
        XCTAssertTrue(persisted.lists.isEmpty)
    }
}
