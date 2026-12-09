import Foundation

enum AccentId: String, Codable, CaseIterable, Sendable { case red, blue, gold, green, slate, ink }
enum CategoryId: String, Codable, CaseIterable, Sendable { case food, movies, music, games, sports, animals, travel, lifestyle, other }
enum ListStatus: String, Codable, Sendable { case draft, ranking, done, archived }
enum Goal: String, Codable, Sendable { case full, podium, top1 }
enum RankingMode: String, Codable, Sendable { case classic, blitz }
enum DuelMode: String, Codable, Sendable { case classic, blitz, rematch, consistency }
enum DuelKind: String, Codable, Sendable { case rank, bracket, insert }
enum RankingPhase: String, Codable, Sendable { case rank, insert }
enum ListSource: String, Codable, Sendable { case blank, template, challenge, champions }
enum Language: String, Codable, CaseIterable, Sendable { case en, ru }
struct AppData: Codable, Equatable, Sendable {
    var schemaVersion = 1
    var lists: [RankList] = []
    var profile = Profile()
    var settings = Settings()
    var onboarding = OnboardingState()
}
struct RankList: Codable, Equatable, Identifiable, Sendable {
    var id = UUID().uuidString
    var title: String
    var emoji: String
    var category: CategoryId
    var accent: AccentId = .red
    var status: ListStatus = .draft
    var goal: Goal = .full
    var mode: RankingMode = .classic
    var items: [Item] = []
    var duels: [Duel] = []
    var order: [String] = []
    var manualOrder: [String]?
    var tierCuts: [Int]?
    var undos = 0
    var phase: RankingPhase?
    var pending: [String] = []
    var above: String?
    var revealSeen = false
    var pinned = false
    var createdAt = Int64(Date().timeIntervalSince1970 * 1000)
    var updatedAt = Int64(Date().timeIntervalSince1970 * 1000)
    var completedAt: Int64?
    var source: ListSource?
}
struct Item: Codable, Equatable, Identifiable, Sendable {
    var id = UUID().uuidString
    var name: String
    var emoji: String?
    var photo: String?
    var seed: Int
    var unranked = false
    var createdAt = Int64(Date().timeIntervalSince1970 * 1000)
}
struct Duel: Codable, Equatable, Identifiable, Sendable {
    var id = UUID().uuidString
    var aId: String
    var bId: String
    var winnerId: String?
    var decisionMs: Int
    var mode: DuelMode
    var kind: DuelKind
    var round: Int
    var createdAt = Int64(Date().timeIntervalSince1970 * 1000)
    var voided = false
}
struct Profile: Codable, Equatable, Sendable {
    var name: String?
    var xp = 0
    var streak = Streak()
    var achievements: [String: Int64] = [:]
    var totals = ProfileTotals()
    var preferredCategories: [CategoryId] = []
    var coachMarks: [String] = []
    var comparesSeen: [String] = []
}
struct Streak: Codable, Equatable, Sendable { var count = 0; var lastDay: String? }
struct ProfileTotals: Codable, Equatable, Sendable {
    var duels = 0, listsDone = 0, ties = 0, undos = 0, timeMs = 0
}
struct Settings: Codable, Equatable, Sendable {
    var theme: Theme = .system
    var accent: AccentId = .red
    var sound = false
    var haptics = true
    var blitzSeconds = 3
    var language: Language = .en
}
struct OnboardingState: Codable, Equatable, Sendable { var step = 0; var done = false }
