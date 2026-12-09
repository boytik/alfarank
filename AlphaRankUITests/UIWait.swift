import XCTest

extension XCUIElement {
    /// Avoid XCTest's initial polling delay when the preceding action has
    /// already made a control available. The original timeout remains intact.
    @MainActor func existsOrWait(timeout: TimeInterval) -> Bool {
        exists || waitForExistence(timeout: timeout)
    }
}
