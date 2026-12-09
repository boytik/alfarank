import Foundation

struct Record: Equatable, Sendable {
    var wins = 0
    var losses = 0
    var ties = 0
    var score: Double { Double(wins) + Double(ties) * 0.5 }
}
func records(_ duels: [Duel]) -> [ID: Record] {
    var result: [ID: Record] = [:]
    for d in duels where !d.voided {
        if d.winnerId == nil {
            result[d.aId, default: Record()].ties += 1
            result[d.bId, default: Record()].ties += 1
        } else if d.winnerId == d.aId {
            result[d.aId, default: Record()].wins += 1
            result[d.bId, default: Record()].losses += 1
        } else if d.winnerId == d.bId {
            result[d.bId, default: Record()].wins += 1
            result[d.aId, default: Record()].losses += 1
        }
    }
    return result
}
struct PositionChange: Equatable, Sendable {
    let itemID: ID
    let seed: Int
    let position: Int
    var difference: Int { seed - position }
}
struct ListStats: Equatable, Sendable {
    let biggestUpset: PositionChange?
    let biggestFall: PositionChange?
    let hardestCall: Duel?
    let fastestPick: Duel?
    let seedAccuracy: Double
    let championRecord: Record
    let duels: Int
    let ties: Int
    let undos: Int
    let timeMs: Int
}
func listStats(_ list: RankList) -> ListStats {
    let active = list.duels.filter { !$0.voided }
    let ranked = Dictionary(list.order.enumerated().map { ($1, $0 + 1) }, uniquingKeysWith: { first,_ in first })
    let original = list.items.filter { item in
        !item.unranked && (list.completedAt.map { item.createdAt <= $0 } ?? true)
    }.sorted { $0.seed < $1.seed }
    let changes = original.compactMap { item in
        ranked[item.id].map { PositionChange(itemID: item.id, seed: item.seed, position: $0) }
    }
    let upset = changes.max { $0.difference < $1.difference }.flatMap { $0.difference >= 2 ? $0 : nil }
    let fall = changes.min { $0.difference < $1.difference }.flatMap { $0.difference <= -2 ? $0 : nil }
    var pairs = 0, correct = 0
    for i in changes.indices {
        for j in changes.indices where j > i {
            pairs += 1
            if changes[i].position < changes[j].position { correct += 1 }
        }
    }
    let slowest = active.max { $0.decisionMs < $1.decisionMs }
    let quickest = active.min { $0.decisionMs < $1.decisionMs }
    let fastest = quickest.flatMap { d in
        d.decisionMs >= 300 && d.decisionMs < (slowest?.decisionMs ?? 0) ? d : nil
    }
    let allRecords = records(active)
    return ListStats(biggestUpset: upset, biggestFall: fall,
                     hardestCall: slowest.flatMap { $0.decisionMs >= 2500 ? $0 : nil },
                     fastestPick: fastest, seedAccuracy: pairs == 0 ? 1 : Double(correct) / Double(pairs),
                     championRecord: list.order.first.flatMap { allRecords[$0] } ?? Record(),
                     duels: active.count, ties: active.filter { $0.winnerId == nil }.count,
                     undos: list.undos, timeMs: active.reduce(0) { $0 + $1.decisionMs })
}
struct Contender: Equatable, Sendable {
    let id: ID
    let score: Double
}
struct Contenders: Equatable, Sendable {
    let top: [Contender]?
    let remaining: Int
}
func contendersSoFar(items: [Item], duels: [Duel], estimatedTotal: Int) -> Contenders {
    let active = duels.filter { !$0.voided }
    let remaining = max(0, estimatedTotal - active.count)
    guard estimatedTotal > 0, active.count >= (estimatedTotal + 1) / 2 else {
        return Contenders(top: nil, remaining: remaining)
    }
    let tally = records(active)
    let ranked = items.filter { !$0.unranked }.sorted {
        let a = tally[$0.id, default: Record()].score, b = tally[$1.id, default: Record()].score
        return a == b ? $0.seed < $1.seed : a > b
    }
    let top = ranked.prefix(3).map { Contender(id: $0.id, score: tally[$0.id, default: Record()].score) }
    return Contenders(top: Array(top), remaining: remaining)
}
