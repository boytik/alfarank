import XCTest
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
@testable import AlphaRank

final class FoundationTests: XCTestCase {
    func testDefaultsAndVersion() throws {
        let data = AppData()
        XCTAssertEqual(data.schemaVersion, 1)
        XCTAssertEqual(data.settings.language, .en)
        XCTAssertEqual(data.settings.theme, .system)
        XCTAssertFalse(data.settings.sound)
        XCTAssertTrue(data.settings.haptics)
        XCTAssertEqual(try Migrations.decode(JSONEncoder().encode(data)), data)
    }
    func testRepositoryRoundTripAndPreservesUnsupportedVersion() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let repo = DataRepository(root: root)
        let initial = try await repo.load()
        XCTAssertEqual(initial, AppData())
        var data = initial
        data.profile.name = "Test"
        data.settings.theme = .dark
        try await repo.save(data)
        let reloaded = try await DataRepository(root: root).load()
        XCTAssertEqual(reloaded, data)
        var future = data
        future.schemaVersion = 2
        let bytes = try JSONEncoder().encode(future)
        let file = root.appendingPathComponent("app-data.json")
        try bytes.write(to: file)
        do {
            _ = try await repo.load()
            XCTFail("Unknown version accepted")
        } catch {
            XCTAssertEqual(error as? RepositoryError, .unsupportedVersion(2))
        }
        XCTAssertEqual(try Data(contentsOf: file), bytes)
    }
    func testPhotoStoreRoundTrip() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = PhotoStore(root: root)
        let context = try XCTUnwrap(CGContext(data: nil, width: 64, height: 32, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        let image = try XCTUnwrap(context.makeImage())
        let data = NSMutableData()
        let destination = try XCTUnwrap(CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
        let key = try await store.put(data as Data)
        let fetched = try await store.get(key)
        let saved = try XCTUnwrap(fetched)
        let source = try XCTUnwrap(CGImageSourceCreateWithData(saved as CFData, nil))
        let result = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil))
        XCTAssertEqual(result.width, 512)
        XCTAssertEqual(result.height, 512)
        let keys = try await store.list()
        XCTAssertEqual(keys, [key])
        try await store.remove(key)
        let deleted = try await store.get(key)
        XCTAssertNil(deleted)
        do { _ = try await store.get("../app-data"); XCTFail("Unsafe key accepted") }
        catch is PhotoStoreError {}
    }
    @MainActor func testRouteParsing() {
        XCTAssertEqual(Route(url: URL(string: "alpharank://c/abc")!), .challenge("abc"))
        XCTAssertEqual(Route(url: URL(string: "alpharank://r/abc")!), .result("abc"))
        XCTAssertNil(Route(url: URL(string: "https://example.com")!))
    }
}
extension FoundationTests: @unchecked Sendable {}
