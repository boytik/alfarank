import XCTest
@testable import AlphaRank

@MainActor final class CoachMarksTests: XCTestCase {
    func testTipsPersistOnlyOnceAndCanReset() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let repo = DataRepository(root: root)
        let store = AppStore(repository: repo); await store.load()
        for tip in CoachTip.allCases {
            XCTAssertFalse(store.hasSeenTip(tip))
            store.markTipSeen(tip)
            store.markTipSeen(tip)
            XCTAssertTrue(store.hasSeenTip(tip))
        }
        XCTAssertEqual(store.data.profile.coachMarks.count, 7)
        let flushed = await store.flushSave(); XCTAssertTrue(flushed)
        let second = AppStore(repository: repo); await second.load()
        XCTAssertTrue(CoachTip.allCases.allSatisfy(second.hasSeenTip))
        let reset = await second.resetTips(); XCTAssertTrue(reset)
        XCTAssertTrue(second.data.profile.coachMarks.isEmpty)
    }
}
