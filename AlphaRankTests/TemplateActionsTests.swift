import XCTest
@testable import AlphaRank

@MainActor final class TemplateActionsTests: XCTestCase {
    func testEveryTemplateCreatesIndependentDraft() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = AppStore(repository: DataRepository(root: root))
        await store.load()
        for template in rankTemplates {
            let id = await store.createTemplateDraft(template)
            let list = try XCTUnwrap(id.flatMap(store.list))
            XCTAssertEqual(list.status, .draft)
            XCTAssertEqual(list.items.map(\.name), template.items.map(\.name))
            XCTAssertEqual(list.items.map(\.emoji), template.items.map(\.emoji))
            XCTAssertEqual(list.items.map(\.seed), Array(1...template.items.count))
            XCTAssertEqual(template.estimatedDuels, maxDuels(template.items.count))
            XCTAssertTrue(list.duels.isEmpty)
        }
        let ids = store.data.lists.flatMap { $0.items.map(\.id) }
        XCTAssertEqual(Set(ids).count, ids.count)
    }
}
