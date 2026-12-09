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
        _ = store.updateDraft(id, edit: DraftEdit(title: "Photos", emoji: "", category: .other, accent: .red, items: [Item(name: "Original", photo: key, seed: 1)]))
        let saved = await store.flushSave(); XCTAssertTrue(saved)
        let copied = await store.duplicateList(id, title: "Photos (copy)")
        let copy = try XCTUnwrap(copied)
        let deleted = await store.deleteList(id); XCTAssertTrue(deleted)
        let afterFirst = try await store.photos.list(); XCTAssertEqual(afterFirst, [key])
        let secondDeleted = await store.deleteList(copy); XCTAssertTrue(secondDeleted)
        let afterSecond = try await store.photos.list(); XCTAssertTrue(afterSecond.isEmpty)
    }
}
