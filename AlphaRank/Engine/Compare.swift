import Foundation

enum TasteVerdict: String, CaseIterable, Sendable {
    case twinTaste, greatMinds, friendlyRivalry, debatableTaste, oppositesAttract
    init(matchPercent: Int) {
        switch matchPercent {
        case 90...: self = .twinTaste
        case 70..<90: self = .greatMinds
        case 50..<70: self = .friendlyRivalry
        case 30..<50: self = .debatableTaste
        default: self = .oppositesAttract
        }
    }
}
struct Disagreement: Equatable, Sendable {
    let item: ID
    let firstPosition: Int
    let secondPosition: Int
    var distance: Int { abs(firstPosition - secondPosition) }
}
struct RankingComparison: Equatable, Sendable {
    let matchPercent: Int
    let sameAlpha: Bool
    let disagreements: [Disagreement]
    let commonCount: Int
    var verdict: TasteVerdict { TasteVerdict(matchPercent: matchPercent) }
}
/// IDs or names must uniquely identify items in each ranking. For names the
/// caller can request case-insensitive matching; displayed values stay original.
func compareRankings(_ first: [ID], _ second: [ID], caseInsensitive: Bool = false) -> RankingComparison {
    func key(_ value: ID) -> ID { caseInsensitive ? value.lowercased() : value }
    let firstKeys = first.map(key), secondKeys = second.map(key)
    let common = Set(firstKeys).intersection(secondKeys)
    var seen = Set<ID>()
    let a = first.filter { common.contains(key($0)) && seen.insert(key($0)).inserted }
    seen.removeAll()
    let b = second.filter { common.contains(key($0)) && seen.insert(key($0)).inserted }
    let positions = Dictionary(uniqueKeysWithValues: b.enumerated().map { (key($1), $0+1) })
    let changes = a.enumerated().compactMap { index, item in
        positions[key(item)].map { Disagreement(item: item, firstPosition: index+1, secondPosition: $0) }
    }
    var pairs = 0, agreed = 0
    for i in changes.indices {
        for j in changes.indices where j > i {
            pairs += 1
            if changes[i].secondPosition < changes[j].secondPosition { agreed += 1 }
        }
    }
    let match = pairs == 0 ? (common.isEmpty ? 0 : 100) : Int((100 * Double(agreed) / Double(pairs)).rounded())
    let sameAlpha = firstKeys.first != nil && firstKeys.first == secondKeys.first
    let disagreements = changes.filter { $0.distance > 0 }.sorted {
        $0.distance == $1.distance ? $0.firstPosition < $1.firstPosition : $0.distance > $1.distance
    }
    return RankingComparison(matchPercent: match, sameAlpha: sameAlpha,
                             disagreements: Array(disagreements.prefix(3)), commonCount: common.count)
}

private func latestDuels(_ duels: [Duel]) -> [Duel] {
    var seen = Set<String>()
    return Array(duels.reversed().filter { !$0.voided && seen.insert(pairKey($0.aId, $0.bId)).inserted }.reversed())
}
func agreedDuels(_ first: [Duel], _ second: [Duel]) -> [Duel] {
    let secondByPair = Dictionary(uniqueKeysWithValues: latestDuels(second).map { (pairKey($0.aId,$0.bId), $0) })
    return latestDuels(first).filter { duel in
        guard let other = secondByPair[pairKey(duel.aId,duel.bId)] else { return false }
        return duel.winnerId == other.winnerId
    }
}
func sharedSeed(_ first: [ID], _ second: [ID], seedOrder: [ID]) -> [ID] {
    let a = Dictionary(first.enumerated().map { ($1, $0) }, uniquingKeysWith: { x,_ in x })
    let b = Dictionary(second.enumerated().map { ($1, $0) }, uniquingKeysWith: { x,_ in x })
    let eligible = seedOrder.enumerated().filter { a[$0.element] != nil && b[$0.element] != nil }
    return eligible.sorted {
        let left = a[$0.element, default: 0] + b[$0.element, default: 0]
        let right = a[$1.element, default: 0] + b[$1.element, default: 0]
        return left == right ? $0.offset < $1.offset : left < right
    }.map(\.element)
}
