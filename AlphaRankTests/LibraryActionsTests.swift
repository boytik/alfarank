import XCTest
@testable import AlphaRank

@MainActor final class LibraryActionsTests: XCTestCase {
    func testSearchFiltersAndPinnedSort() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let repository = DataRepository(root: root)
        var data = AppData()
        data.lists = [
            RankList(id: "pizza", title: "Pizza", emoji: "🍕", category: .food, items: [Item(name: "Pepperoni", seed: 1)], updatedAt: 1),
            RankList(id: "movies", title: "Movies", emoji: "🎬", category: .movies, updatedAt: 2),
            RankList(id: "archive", title: "Archived", emoji: "", category: .food, status: .archived, updatedAt: 3)
        ]
        try await repository.save(data)
        let store = AppStore(repository: repository); await store.load()
        XCTAssertEqual(store.library(query: "PEP").map(\.id), ["pizza"])
        XCTAssertEqual(store.library().map(\.id), ["movies", "pizza"])
        XCTAssertEqual(store.library(filter: .archived).map(\.id), ["archive"])
        XCTAssertEqual(store.library(category: .food).map(\.id), ["pizza"])
        let pinned = await store.togglePin("pizza"); XCTAssertTrue(pinned)
        XCTAssertEqual(store.library(sort: .alphabetic).map(\.id), ["pizza", "movies"])
    }
}
