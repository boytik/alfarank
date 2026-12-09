import Foundation

/// Rebuild the engine's complete input from the persisted list and active log.
func snapshot(_ list: RankList) -> Snapshot {
    let active = list.items.filter { !$0.unranked }.sorted { $0.seed < $1.seed }.map(\.id)
    let pending = list.pending.filter { active.contains($0) }
    let activeSet = Set(active)
    return Snapshot(goal: list.goal, phase: list.phase ?? .rank, seedOrder: active,
                    order: list.order.filter { activeSet.contains($0) && !pending.contains($0) },
                    pending: pending, above: list.above.flatMap { activeSet.contains($0) ? $0 : nil },
                    duels: list.duels.filter { !$0.voided && activeSet.contains($0.aId) && activeSet.contains($0.bId) })
}
extension RankList {
    var visibleOrder: [ID] { manualOrder ?? order }
    var activeItems: [Item] { items.filter { !$0.unranked }.sorted { $0.seed < $1.seed } }
    var currentPhaseDuels: [Duel] {
        let active = snapshot(self).duels
        if phase == .insert {
            let ids = Set(pending)
            return active.filter { $0.kind == .insert && (ids.contains($0.aId) || ids.contains($0.bId)) }
        }
        return active
    }
}
