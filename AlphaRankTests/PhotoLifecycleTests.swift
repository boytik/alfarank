import XCTest
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
@testable import AlphaRank

@MainActor final class PhotoLifecycleTests: XCTestCase {
    func testSharedPhotoRetainedUntilLastItemRemoved() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let repo = DataRepository(root: root)
        let store = AppStore(repository: repo); await store.load()
        let context = try XCTUnwrap(CGContext(data: nil, width: 64, height: 32, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        let image = try XCTUnwrap(context.makeImage())
        let bytes = NSMutableData()
        let destination = try XCTUnwrap(CGImageDestinationCreateWithData(bytes, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
        let original = await store.createDraft()
        let id = try XCTUnwrap(original)
        let key = try await store.photos.put(bytes as Data)
        _ = store.updateDraft(id, edit: DraftEdit(title: "Photos", emoji: "", category: .other, accent: .red, items: [Item(name: "Original", photo: key, seed: 1), Item(name: "Other", seed: 2)]))
        let saved = await store.flushSave(); XCTAssertTrue(saved)
        let copied = await store.duplicateList(id, title: "Photos (copy)")
        let copy = try XCTUnwrap(copied)
        let deleted = await store.deleteList(id); XCTAssertTrue(deleted)
        let afterFirst = try await store.photos.list(); XCTAssertEqual(afterFirst, [key])
        let started = await store.startRanking(copy); XCTAssertTrue(started)
        guard case let .ask(pair)? = store.currentPlan(copy) else { return XCTFail("Missing duel") }
        _ = await store.answer(copy, top: pair.aId, bottom: pair.bId, winner: pair.aId, decisionMs: 100)
        let ranked = try XCTUnwrap(store.list(copy))
        XCTAssertEqual(ranked.status, .done)
        let edit = DraftEdit(title: ranked.title, emoji: ranked.emoji, category: ranked.category, accent: ranked.accent,
                            items: ranked.items.filter { $0.photo == nil })
        let removed = await store.updateRankedList(copy, edit: edit); XCTAssertTrue(removed)
        XCTAssertEqual(store.list(copy)?.status, .draft)
        let afterSecond = try await store.photos.list(); XCTAssertTrue(afterSecond.isEmpty)
    }
}
