import XCTest
@testable import AlphaRank

@MainActor final class TierActionsTests: XCTestCase {
    func testManualBoundaryPersistsAndInsertionShiftsCounts() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let repo = DataRepository(root: root)
        var data = AppData()
        let items = (1...16).map { Item(id: "i\($0)", name: "Item \($0)", seed: $0) }
        data.lists = [RankList(id: "r", title: "Ranked", emoji: "", category: .other, status: .done, items: items, order: items.map(\.id))]
        try await repo.save(data)
        let store = AppStore(repository: repo); await store.load()
        let list = try XCTUnwrap(store.list("r"))
        XCTAssertEqual(store.rankTierCounts(list), [3,5,5,3])
        let moved = await store.shiftTierBoundary("r", boundary: 1, delta: 2); XCTAssertTrue(moved)
        XCTAssertEqual(store.list("r")?.tierCuts, [5,3,5,3])
        let second = AppStore(repository: repo); await second.load()
        XCTAssertEqual(second.list("r")?.tierCuts, [5,3,5,3])
        let invalid = await second.setTierCuts("r", cuts: [0,8,5,3]); XCTAssertFalse(invalid)
        let added = await second.beginInsertion("r", items: [Item(name: "Added", seed: 17)])
        XCTAssertTrue(added)
        while case .ask(let ask)? = second.currentPlan("r") {
            _ = await second.answer("r", top: ask.aId, bottom: ask.bId, winner: ask.aId, decisionMs: 100)
        }
        let result = try XCTUnwrap(second.list("r"))
        XCTAssertEqual(result.tierCuts?.reduce(0,+), 17)
        XCTAssertEqual(result.order.count, 17)
        let reset = await second.setTierCuts("r", cuts: nil); XCTAssertTrue(reset)
        XCTAssertNil(second.list("r")?.tierCuts)
    }
}
