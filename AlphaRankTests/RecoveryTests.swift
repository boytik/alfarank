import XCTest
@testable import AlphaRank

@MainActor final class RecoveryTests: XCTestCase {
    func testUnreadableDataPreservedBeforeFreshStart() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let repo = DataRepository(root: root)
        try await repo.save(AppData())
        let broken = Data("{invalid json".utf8)
        try broken.write(to: repo.dataURL)
        let store = AppStore(repository: repo)
        await store.load()
        XCTAssertTrue(store.loaded)
        XCTAssertFalse(store.loadFailed)
        XCTAssertEqual(store.data, AppData())
        XCTAssertEqual(store.recoveryFiles.count, 1)
        XCTAssertEqual(try Data(contentsOf: XCTUnwrap(store.recoveryFiles.first)), broken)
        let clean = try await repo.load()
        XCTAssertEqual(clean, AppData())
        let reloaded = AppStore(repository: repo); await reloaded.load()
        XCTAssertEqual(reloaded.recoveryFiles, store.recoveryFiles)
    }
}
