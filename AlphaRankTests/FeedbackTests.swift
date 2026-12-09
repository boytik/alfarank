import XCTest
@testable import AlphaRank

@MainActor private final class HapticRecorder: HapticService {
    var count = 0
    func play(_ event: HapticEvent) { count += 1 }
}
@MainActor private final class SoundRecorder: SoundService {
    var count = 0
    func play(_ event: SoundEvent) { count += 1 }
}
@MainActor final class FeedbackTests: XCTestCase {
    func testIndependentFeedbackAndReducedMotion() {
        let h = HapticRecorder(), s = SoundRecorder()
        let feedback = Feedback(haptics: h, sounds: s)
        var settings = Settings()
        feedback.choice(settings: settings, final: false)
        XCTAssertEqual(h.count, 1); XCTAssertEqual(s.count, 0)
        settings.haptics = false; settings.sound = true
        feedback.choice(settings: settings, final: true)
        feedback.transition(settings: settings, reducedMotion: true)
        feedback.undo(settings: settings)
        XCTAssertEqual(h.count, 1); XCTAssertEqual(s.count, 1)
        feedback.transition(settings: settings, reducedMotion: false)
        XCTAssertEqual(s.count, 2)
    }
    func testBundledSoundsUnder30KB() throws {
        for name in ["tap", "whoosh", "fanfare"] {
            let url = try XCTUnwrap(Bundle.main.url(forResource: name, withExtension: "wav"))
            XCTAssertLessThanOrEqual(try Data(contentsOf: url).count, 30_000)
        }
    }
}
