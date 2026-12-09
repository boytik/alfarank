import XCTest
@testable import AlphaRank

@MainActor final class CompletedEditTests: XCTestCase {
    func testRenameRemoveAndReturnToDraft() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let repository = DataRepository(root: root)
        var data = AppData()
        let items = [Item(id: "a", name: "A", seed: 1), Item(id: "b", name: "B", seed: 2), Item(id: "c", name: "C", seed: 3)]
        let duels = [Duel(aId: "a", bId: "b", winnerId: "a", decisionMs: 20, mode: .classic, kind: .rank, round: 1),
                     Duel(aId: "b", bId: "c", winnerId: "b", decisionMs: 20, mode: .classic, kind: .rank, round: 2)]
        data.lists = [RankList(id: "ranked", title: "Three", emoji: "", category: .other, status: .done, items: items, duels: duels,
                               order: ["a","b","c"], manualOrder: ["c","b","a"], tierCuts: [1,1,1,0])]
        try await repository.save(data)
        let store = AppStore(repository: repository); await store.load()
        var edit = DraftEdit(title: "Edited", emoji: "✨", category: .food, accent: .gold, items: items)
        edit.items[0].name = "Renamed"
        edit.items.remove(at: 1)
        let saved = await store.updateRankedList("ranked", edit: edit); XCTAssertTrue(saved)
        let result = try XCTUnwrap(store.list("ranked"))
        XCTAssertEqual(result.order, ["a","c"])
        XCTAssertEqual(result.visibleOrder, ["c","a"])
        XCTAssertEqual(result.items.map(\.name), ["Renamed","C"])
        XCTAssertTrue(result.duels.allSatisfy(\.voided))
        XCTAssertEqual(result.tierCuts?.reduce(0,+), 2)
        edit.items.removeLast()
        let shrunk = await store.updateRankedList("ranked", edit: edit); XCTAssertTrue(shrunk)
        XCTAssertEqual(store.list("ranked")?.status, .draft)
        XCTAssertEqual(store.list("ranked")?.order, [])
    }
}
