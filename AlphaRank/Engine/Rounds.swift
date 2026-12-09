import Foundation

enum RoundName: Equatable, Sendable {
    case roundOf(Int)
    case quarterfinals
    case semifinals
    case final
    case numbered(round: Int, total: Int)
}

/// Sports names only when the full-ranking tree is balanced. The caller
/// uses the numbered case for knockout rounds with irregular pools.
func roundName(n: Int, round: Int, goal: Goal = .full) -> RoundName {
    let total = totalRounds(n)
    guard goal == .full, n >= 2, n.nonzeroBitCount == 1, (1...total).contains(round) else {
        return .numbered(round: round, total: total)
    }
    switch total - round {
    case 0: return .final
    case 1: return .semifinals
    case 2: return .quarterfinals
    default: return .roundOf(1 << (total - round + 1))
    }
}
