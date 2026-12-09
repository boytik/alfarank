import XCTest
@testable import AlphaRank

@MainActor final class ItemActionsTests: XCTestCase {
    func testRelationsAndExclusionPreserveRemainingOrder() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let repo = DataRepository(root: root)
        let items = ["a","b","c","d"].enumerated().map { Item(id:$1, name:$1, seed:$0+1) }
        var list = RankList(id: "r", title:"Test", emoji:"", category:.other, status:.done, items: items, order:["a","b","c","d"])
        list.duels = [
            Duel(aId:"a",bId:"b",winnerId:"a",decisionMs:100,mode:.classic,kind:.rank,round:1),
            Duel(aId:"c",bId:"b",winnerId:"c",decisionMs:100,mode:.classic,kind:.rank,round:2),
            Duel(aId:"b",bId:"d",winnerId:nil,decisionMs:100,mode:.classic,kind:.rank,round:2)
        ]
        XCTAssertEqual(itemRelations("b", in:list), ItemRelations(beat:[],lost:["a","c"],tied:["d"]))
        var data = AppData(); data.lists = [list]; try await repo.save(data)
        let store = AppStore(repository:repo); await store.load()
        let renamed = await store.renameRankedItem("r", itemID:"b", name:"Beta"); XCTAssertTrue(renamed)
        XCTAssertEqual(store.list("r")?.order,list.order)
        let excluded = await store.excludeRankedItem("r",itemID:"b"); XCTAssertTrue(excluded)
        let result = try XCTUnwrap(store.list("r"))
        XCTAssertEqual(result.order,["a","c","d"])
        XCTAssertTrue(result.items.first { $0.id == "b" }?.unranked == true)
        XCTAssertTrue(result.duels.allSatisfy(\.voided))
    }
}
