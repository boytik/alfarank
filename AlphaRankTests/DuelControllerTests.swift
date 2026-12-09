import XCTest
@testable import AlphaRank

@MainActor
final class DuelControllerTests:XCTestCase {
    private func prepared(_ store:AppStore) async throws -> ID {
        await store.load()
        let result=await store.createDraft()
        let id=try XCTUnwrap(result)
        _=store.updateDraft(id,edit:DraftEdit(title:"Final",emoji:"",category:.other,accent:.red,
            items:[Item(id:"a",name:"A",seed:1),Item(id:"b",name:"B",seed:2)]))
        let started=await store.startRanking(id)
        XCTAssertTrue(started)
        return id
    }
    func testCompletionAndRapidDoubleTap() async throws {
        let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let repo=DataRepository(root:root)
        let store=AppStore(repository:repo)
        let id=try await prepared(store)
        let controller=DuelController(store:store,id:id)
        controller.refresh()
        let pair=try XCTUnwrap(controller.pair)
        XCTAssertFalse(pair.ask.allowTie)
        await controller.choose(pair.top,reducedMotion:true)
        XCTAssertEqual(store.list(id)?.duels.count,0)
        try await Task.sleep(for:.milliseconds(350))
        async let first:Void=controller.choose(pair.top,reducedMotion:true)
        async let second:Void=controller.choose(pair.bottom,reducedMotion:true)
        _=await(first,second)
        XCTAssertTrue(controller.finished)
        XCTAssertEqual(controller.completedCount,1)
        XCTAssertEqual(controller.totalCount,1)
        XCTAssertEqual(store.list(id)?.duels.count,1)
        XCTAssertEqual(store.list(id)?.status,.done)
        let saved=try await repo.load()
        XCTAssertEqual(saved,store.data)
    }
    func testFailedSaveDoesNotPublishAnswer() async throws {
        let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let moved=root.appendingPathExtension("backup")
        defer { try? FileManager.default.removeItem(at:root);try? FileManager.default.removeItem(at:moved) }
        let repo=DataRepository(root:root)
        let store=AppStore(repository:repo)
        let id=try await prepared(store)
        guard case .ask(let ask)?=store.currentPlan(id) else { return XCTFail("Missing ask") }
        let prior=store.data
        try FileManager.default.moveItem(at:root,to:moved)
        try Data().write(to:root)
        let result=await store.answer(id,top:ask.aId,bottom:ask.bId,winner:ask.aId,decisionMs:20)
        XCTAssertNil(result)
        XCTAssertEqual(store.data,prior)
        XCTAssertTrue(store.mutationFailed)
        try FileManager.default.removeItem(at:root)
        try FileManager.default.moveItem(at:moved,to:root)
        let persisted=try await repo.load()
        XCTAssertEqual(persisted,prior)
        let retried=await store.answer(id,top:ask.aId,bottom:ask.bId,winner:ask.aId,decisionMs:20)
        XCTAssertEqual(retried,.done(Done(order:[ask.aId,ask.bId])))
        XCTAssertFalse(store.mutationFailed)
    }
}
