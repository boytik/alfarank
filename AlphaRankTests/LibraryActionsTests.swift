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
    func testCopyArchiveAndUndoPreserveOriginal() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let repository = DataRepository(root: root)
        var data = AppData()
        let original = RankList(id: "original", title: "Favorites", emoji: "", category: .food, status: .done,
            items: [Item(id: "a", name: "Pizza", seed: 1), Item(id: "b", name: "Sushi", seed: 2)],
            duels: [Duel(aId: "a", bId: "b", winnerId: "a", decisionMs: 20, mode: .classic, kind: .rank, round: 1)],
            order: ["a", "b"], manualOrder: ["b", "a"])
        data.lists = [original]
        try await repository.save(data)
        let store = AppStore(repository: repository); await store.load()
        let copyID = await store.duplicateList(original.id, title: "Favorites (copy)")
        let copy = try XCTUnwrap(copyID.flatMap(store.list))
        XCTAssertEqual(copy.status, .draft)
        XCTAssertEqual(copy.items.map(\.name), original.items.map(\.name))
        XCTAssertTrue(copy.duels.isEmpty)
        XCTAssertTrue(Set(copy.items.map(\.id)).isDisjoint(with: original.items.map(\.id)))
        let archived = await store.archiveList(original.id, archived: true); XCTAssertTrue(archived)
        XCTAssertEqual(store.library(filter: .archived).map(\.id), [original.id])
        let restored = await store.archiveList(original.id, archived: false); XCTAssertTrue(restored)
        XCTAssertEqual(store.list(original.id), original)
        let deleted = await store.deleteForUndo(original.id); XCTAssertTrue(deleted)
        XCTAssertNil(store.list(original.id))
        let undone = await store.restoreDeletion(); XCTAssertTrue(undone)
        XCTAssertEqual(store.list(original.id), original)
    }
}
