import XCTest
@testable import AlphaRank

@MainActor final class OnboardingActionsTests: XCTestCase {
    func testOnboardingTransitionsAndTrialIsolation() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let repo = DataRepository(root: root)
        let store = AppStore(repository: repo); await store.load()
        let step = await store.advanceOnboarding(step: 3); XCTAssertTrue(step)
        let reloaded = AppStore(repository: repo); await reloaded.load()
        XCTAssertEqual(reloaded.data.onboarding.step, 3)
        XCTAssertTrue(reloaded.data.lists.isEmpty)
        let advanced = await reloaded.advanceOnboarding(step: 4, categories: [.music, .food], name: "Alex")
        XCTAssertTrue(advanced)
        XCTAssertEqual(reloaded.recommendedTemplate.category, .music)
        let finished = await reloaded.completeOnboarding(template: reloaded.recommendedTemplate)
        XCTAssertTrue(finished)
        XCTAssertTrue(reloaded.data.onboarding.done)
        XCTAssertEqual(reloaded.data.profile.totals, ProfileTotals())
        XCTAssertEqual(reloaded.data.lists.count, 1)
        XCTAssertTrue(reloaded.data.lists[0].duels.isEmpty)
        XCTAssertEqual(reloaded.data.profile.name, "Alex")
    }
}
