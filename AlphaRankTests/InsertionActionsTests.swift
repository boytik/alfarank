import XCTest
@testable import AlphaRank

@MainActor
final class InsertionActionsTests:XCTestCase {
    func testInsertionManualConfirmationResumeAndBound() async throws {
        let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let repo=DataRepository(root:root)
        let items=(1...16).map { Item(id:"i\($0)",name:"Item \($0)",seed:$0) }
        let original=items.map(\.id)
        let existing=RankList(title:"Sixteen",emoji:"",category:.other,status:.done,items:items,order:original,manualOrder:Array(original.reversed()),completedAt:1)
        var data=AppData();data.lists=[existing]
        try await repo.save(data)
        let store=AppStore(repository:repo);await store.load()
        let input=[Item(id:"new",name:"New",seed:1),Item(id:"duplicate",name:"item 1",seed:2)]
        let preview=store.previewInsertion(existing,items:input)
        XCTAssertEqual(preview.items.map(\.id),["new"])
        XCTAssertEqual(preview.duplicatesSkipped,1)
        XCTAssertEqual(preview.estimatedDuels,5)
        let cancelled=await store.beginInsertion(existing.id,items:input)
        XCTAssertFalse(cancelled)
        XCTAssertEqual(store.list(existing.id),existing)
        let accepted=await store.beginInsertion(existing.id,items:input,replaceManualOrder:true)
        XCTAssertTrue(accepted)
        XCTAssertEqual(store.list(existing.id)?.phase,.insert)
        XCTAssertNil(store.list(existing.id)?.manualOrder)
        XCTAssertEqual(store.list(existing.id)?.order,original)
        XCTAssertEqual(store.list(existing.id)?.items.last?.seed,17)
        var truth=original;truth.insert("new",at:3)
        func winner(_ a:ID,_ b:ID)->ID {
            (truth.firstIndex(of:a) ?? 99)<(truth.firstIndex(of:b) ?? 99) ? a:b
        }
        guard case .ask(let first)?=store.currentPlan(existing.id) else { return XCTFail("Missing insertion") }
        _=await store.answer(existing.id,top:first.aId,bottom:first.bId,winner:winner(first.aId,first.bId),decisionMs:10)
        let expected=store.currentPlan(existing.id)
        let restored=AppStore(repository:repo);await restored.load()
        XCTAssertEqual(restored.currentPlan(existing.id),expected)
        while case .ask(let ask)?=restored.currentPlan(existing.id) {
            _=await restored.answer(existing.id,top:ask.aId,bottom:ask.bId,winner:winner(ask.aId,ask.bId),decisionMs:10)
        }
        let result=try XCTUnwrap(restored.list(existing.id))
        XCTAssertEqual(result.status,.done)
        XCTAssertEqual(result.order,truth)
        XCTAssertTrue(result.pending.isEmpty)
        XCTAssertNil(result.phase)
        XCTAssertLessThanOrEqual(result.duels.count,5)
        XCTAssertTrue(result.duels.allSatisfy{$0.aId=="new" || $0.bId=="new"})
        XCTAssertEqual(result.completedAt,existing.completedAt)
    }
}
