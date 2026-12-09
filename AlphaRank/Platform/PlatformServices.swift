import Foundation
import SwiftUI

enum HapticEvent: Sendable { case selection, impact, success }
@MainActor protocol HapticService { func play(_ event: HapticEvent) }
enum SoundEvent: Sendable { case selection, tie, final }
@MainActor protocol SoundService { func play(_ event: SoundEvent) }
@MainActor protocol PhotoLibraryService { func saveImage(_ data: Data) async throws }
@MainActor protocol ShareService { func share(_ items: [Any]) }
@MainActor protocol NotificationService {
    func requestPermission() async throws -> Bool
    func cancelReminder(id: String)
}
protocol PhotoStorage: Sendable {
    func put(_ bytes: Data) async throws -> String
    func get(_ key: String) async throws -> Data?
    func remove(_ key: String) async throws
    func list() async throws -> [String]
}
extension PhotoStore: PhotoStorage {}
