import Foundation

enum RematchOutcome: Equatable {
    case same
    case tied
    case pending(item: ID, from: Int)
    case moved(item: ID, from: Int, to: Int)
}

/// Rematch retains the old order until insertion completes. snapshot removes
/// pending IDs, so the pure engine sees the correct comparison window.
extension AppStore {
    func runRematch(_ id: ID, item: ID, opponent: ID, winner: ID?, decisionMs: Int, replaceManual: Bool) async -> RematchOutcome? {
        guard let index = data.lists.firstIndex(where: { $0.id == id && $0.status == .done && $0.goal == .full }),
              item != opponent, winner == nil || winner == item || winner == opponent else { return nil }
        var candidate = data
        var list = candidate.lists[index]
        guard list.manualOrder == nil || replaceManual,
              let a = list.order.firstIndex(of: item), let b = list.order.firstIndex(of: opponent) else { return nil }
        if let winner, (winner == item && a < b) || (winner == opponent && b < a) { return .same }

        let time = timestamp()
        if let winner {
            let loser = winner == item ? opponent : item
            let original = list.order.firstIndex(of: winner)! + 1
            for index in list.duels.indices where list.duels[index].aId == winner || list.duels[index].bId == winner {
                list.duels[index].voided = true
            }
            list.duels.append(Duel(aId: item, bId: opponent, winnerId: winner, decisionMs: max(0, decisionMs), mode: .rematch, kind: .insert, round: 0, createdAt: time))
            list.pending = [winner]; list.above = loser; list.phase = .insert
            list.status = .ranking; list.manualOrder = nil; list.updatedAt = time
            var outcome = RematchOutcome.pending(item: winner, from: original)
            if case .done(let result) = plan(snapshot(list)) {
                applyInsertionResult(&list, result.order)
                outcome = .moved(item: winner, from: original, to: (result.order.firstIndex(of: winner) ?? 0) + 1)
            }
            candidate.lists[index] = list
            accrueDuel(&candidate.profile, at: Date(timeIntervalSince1970: Double(time) / 1000), decisionMs: decisionMs, tied: false)
            let earned = unlockAchievements(&candidate, event: list.status == .done ? .rematchChanged : .duel, at: time)
            guard await commit(candidate) else { return nil }
            presentAchievements(earned)
            return outcome
        } else {
            for index in list.duels.indices where pairKey(list.duels[index].aId, list.duels[index].bId) == pairKey(item, opponent) {
                list.duels[index].voided = true
            }
            list.duels.append(Duel(aId: item, bId: opponent, winnerId: nil, decisionMs: max(0, decisionMs), mode: .rematch, kind: .insert, round: 0, createdAt: time))
            list.updatedAt = time
            candidate.lists[index] = list
            accrueDuel(&candidate.profile, at: Date(timeIntervalSince1970: Double(time) / 1000), decisionMs: decisionMs, tied: true)
            let earned = unlockAchievements(&candidate, event: .duel, at: time)
            guard await commit(candidate) else { return nil }
            presentAchievements(earned)
            return .tied
        }
    }
    func applyInsertionResult(_ list: inout RankList, _ result: [ID]) {
        if var cuts = list.tierCuts {
            let pending = Set(list.pending)
            for position in list.order.indices.reversed() where pending.contains(list.order[position]) {
                cuts = tierCutsAfterRemoval(cuts, position: position+1) ?? tierCounts(list.order.count - 1)
            }
            for (position, itemID) in result.enumerated() where pending.contains(itemID) {
                cuts = tierCutsAfterInsertion(cuts, position: position+1) ?? tierCounts(result.count)
            }
            list.tierCuts = cuts
        }
        list.order = result; list.phase = nil; list.pending = []; list.above = nil; list.status = .done
    }
}
