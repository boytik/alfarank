import Foundation

struct ItemRelations: Equatable {
    var beat: [ID] = []
    var lost: [ID] = []
    var tied: [ID] = []
}
func itemRelations(_ item: ID, in list: RankList) -> ItemRelations {
    var result = ItemRelations()
    let valid = Set(list.items.filter { !$0.unranked }.map(\.id))
    for duel in list.duels where !duel.voided && (duel.aId == item || duel.bId == item) {
        let other = duel.aId == item ? duel.bId : duel.aId
        guard valid.contains(other) else { continue }
        if duel.winnerId == item { result.beat.append(other) }
        else if duel.winnerId == nil { result.tied.append(other) }
        else { result.lost.append(other) }
    }
    return result
}
extension AppStore {
    func renameRankedItem(_ id: ID, itemID: ID, name: String) async -> Bool {
        guard let list = list(id), let index = list.items.firstIndex(where: { $0.id == itemID }) else { return false }
        var items = list.items; items[index].name = name
        return await updateRankedList(id, edit: DraftEdit(title: list.title, emoji: list.emoji, category: list.category, accent: list.accent, items: items))
    }
    func deleteRankedItem(_ id: ID, itemID: ID) async -> Bool {
        guard let list = list(id), list.items.contains(where: { $0.id == itemID }) else { return false }
        return await updateRankedList(id, edit: DraftEdit(title: list.title, emoji: list.emoji, category: list.category, accent: list.accent, items: list.items.filter { $0.id != itemID }))
    }
    func excludeRankedItem(_ id: ID, itemID: ID) async -> Bool {
        guard let index = data.lists.firstIndex(where: { $0.id == id && $0.status == .done }),
              let itemIndex = data.lists[index].items.firstIndex(where: { $0.id == itemID && !$0.unranked }) else { return false }
        var candidate = data
        var list = candidate.lists[index]
        if let position = list.visibleOrder.firstIndex(of: itemID), let cuts = list.tierCuts {
            list.tierCuts = tierCutsAfterRemoval(cuts, position: position + 1)
        }
        list.items[itemIndex].unranked = true
        list.order.removeAll { $0 == itemID }; list.manualOrder?.removeAll { $0 == itemID }
        if list.manualOrder == list.order { list.manualOrder = nil }
        for index in list.duels.indices where list.duels[index].aId == itemID || list.duels[index].bId == itemID { list.duels[index].voided = true }
        if list.activeItems.count < 2 {
            list.status = .draft; list.order = []; list.manualOrder = nil; list.tierCuts = nil
            list.completedAt = nil; list.revealSeen = false
        }
        list.updatedAt = timestamp(); candidate.lists[index] = list
        return await commit(candidate)
    }
}
