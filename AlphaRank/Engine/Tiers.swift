import Foundation

/// Counts are carried in the fixed S, A, B, C order, as in persisted tierCuts.
func tierCounts(_ n: Int) -> [Int] {
    switch n {
    case ...0: return [0, 0, 0, 0]
    case 1: return [1, 0, 0, 0]
    case 2: return [1, 1, 0, 0]
    case 3: return [1, 1, 1, 0]
    default:
        let s = max(1, Int((Double(n) * 0.2).rounded()))
        let a = max(1, Int((Double(n) * 0.3).rounded()))
        var b = max(1, Int((Double(n) * 0.3).rounded()))
        var c = n - s - a - b
        if c < 1 { b -= 1; c += 1 }
        return [s, a, b, c]
    }
}
func tierOf(position: Int, cuts: [Int]) -> Tier? {
    guard position > 0, cuts.count == 4, cuts.allSatisfy({ $0 >= 0 }) else { return nil }
    var end = 0
    for (tier, count) in zip(Tier.allCases, cuts) {
        end += count
        if position <= end { return tier }
    }
    return nil
}
/// Position is one-based in the resulting order. At an existing boundary
/// the inserted item joins the tier previously occupying that position.
func tierCutsAfterInsertion(_ cuts: [Int], position: Int) -> [Int]? {
    guard cuts.count == 4, cuts.allSatisfy({ $0 >= 0 }), position > 0,
          position <= cuts.reduce(0, +) + 1 else { return nil }
    if cuts.reduce(0,+) == 0 { return tierCounts(1) }
    let tier = tierOf(position: min(position, cuts.reduce(0,+)), cuts: cuts)
    guard let tier, let index = Tier.allCases.firstIndex(of: tier) else { return nil }
    var result = cuts
    result[index] += 1
    return result
}
/// Position is one-based in the previous order. An empty S returns to auto.
func tierCutsAfterRemoval(_ cuts: [Int], position: Int) -> [Int]? {
    guard let tier = tierOf(position: position, cuts: cuts),
          let index = Tier.allCases.firstIndex(of: tier) else { return nil }
    var result = cuts
    result[index] -= 1
    return result[0] == 0 ? tierCounts(result.reduce(0,+)) : result
}
