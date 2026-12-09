import Foundation

typealias ID = String
enum Goal: String, Codable, Sendable { case full, podium, top1 }
enum DuelMode: String, Codable, Sendable { case classic, blitz, rematch, consistency }
enum DuelKind: String, Codable, Sendable { case rank, bracket, insert }
enum RankingPhase: String, Codable, Sendable { case rank, insert }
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

typealias AskKind = DuelKind
enum Tier: String, CaseIterable, Codable, Sendable { case s = "S", a = "A", b = "B", c = "C" }
struct Ask: Equatable, Codable, Sendable {
    let aId: ID
    let bId: ID
    let kind: AskKind
    let round: Int
    let totalRounds: Int
    let decidesAlpha: Bool
    let allowTie: Bool
}
struct Snapshot: Equatable, Codable, Sendable {
    var goal: Goal = .full
    var phase: RankingPhase = .rank
    var seedOrder: [ID] = []
    var order: [ID] = []
    var pending: [ID] = []
    var above: ID?
    var duels: [Duel] = []
}
struct Done: Equatable, Codable, Sendable {
    let order: [ID]
    var champion: ID?
    var podium: [ID]?
}
enum Plan: Equatable, Sendable {
    case ask(Ask)
    case done(Done)
}
