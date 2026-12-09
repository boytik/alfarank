import XCTest
@testable import AlphaRank

@MainActor final class ShareRendererTests: XCTestCase {
    func testThreePixelFormatsAndText() async throws {
        let items = (1...16).map { Item(id:"i\($0)", name:"Favorite item \($0)", seed:$0) }
        let list = RankList(title:"Favorites",emoji:"🏆",category:.other,status:.done,items:items,order:items.map(\.id))
        let photos=PhotoStore(root:FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        for (format,height) in [(ShareFormat.story,1920),(.post,1350),(.square,1080)] {
            let result = await ShareRenderer.render(list:list,format:format,photos:photos,locale:Locale(identifier:"en"))
            let image = try XCTUnwrap(result?.cgImage)
            XCTAssertEqual(image.width,1080); XCTAssertEqual(image.height,height)
            if let result {
                let attachment = XCTAttachment(image: result)
                attachment.name = "Share card " + format.rawValue
                attachment.lifetime = .keepAlways
                add(attachment)
            }
        }
        let text = ShareRenderer.text(list:list,locale:Locale(identifier:"en"))
        XCTAssertTrue(text.contains("👑 1. Favorite item 1"))
        XCTAssertTrue(text.contains("16. Favorite item 16"))
        XCTAssertTrue(text.hasSuffix("Ranked with Alpha Rank"))
    }
}
