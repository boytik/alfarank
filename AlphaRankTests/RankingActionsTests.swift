import XCTest
@testable import AlphaRank

@MainActor
final class RankingActionsTests:XCTestCase {
    func testManualOrderPersistsAndResetsWithTiers() async throws {
        let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let repo=DataRepository(root:root)
        var data=AppData()
        let items=(1...8).map { Item(id:"i\($0)",name:"Item \($0)",seed:$0) }
        let order=items.map(\.id)
        let tie=Duel(aId:"i2",bId:"i3",winnerId:nil,decisionMs:1,mode:.classic,kind:.rank,round:1)
        let list=RankList(title:"Eight",emoji:"",category:.other,status:.done,items:items,duels:[tie],order:order)
        data.lists=[list]
        try await repo.save(data)
        let store=AppStore(repository:repo);await store.load()
        let changed=order.reversed()
        let saved=await store.setManualOrder(list.id,order:Array(changed));XCTAssertTrue(saved)
        XCTAssertEqual(store.list(list.id)?.visibleOrder,Array(changed))
        XCTAssertEqual(store.list(list.id)?.order,order)
        let rejected=await store.setManualOrder(list.id,order:["i1"]);XCTAssertFalse(rejected)
        let restored=AppStore(repository:repo);await restored.load()
        let restoredList=try XCTUnwrap(restored.list(list.id))
        XCTAssertEqual(restoredList.visibleOrder,Array(changed))
        XCTAssertEqual(restored.rankTierCounts(restoredList),[2,2,2,2])
        XCTAssertEqual(restored.rankTier(restoredList,position:8),.c)
        XCTAssertTrue(restored.areTied(restoredList,"i3","i2"))
        XCTAssertFalse(restored.areTied(restoredList,"i1","i2"))
        let reset=await restored.setManualOrder(list.id,order:nil);XCTAssertTrue(reset)
        XCTAssertEqual(restored.list(list.id)?.visibleOrder,order)
        XCTAssertNil(restored.list(list.id)?.manualOrder)
    }
}
