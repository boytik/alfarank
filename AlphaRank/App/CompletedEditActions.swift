import Foundation

extension AppStore {
    /// Preserve the surviving item IDs and every valid comparison.
    func updateRankedList(_ id: ID, edit: DraftEdit, untitled: String = "Untitled list") async -> Bool {
        guard let index = data.lists.firstIndex(where: { $0.id == id && ($0.status == .done || $0.status == .ranking) }) else { return false }
        var candidate = data
        var list = candidate.lists[index]
        let cleaned = normalizeDraft(edit, untitled: untitled)
        let value = cleaned.edit
        let originalIDs = Set(list.items.map(\.id))
        let newIDs = Set(value.items.map(\.id))
        guard cleaned.duplicatesSkipped == 0, value.items.count == edit.items.count,
              newIDs.count == value.items.count, newIDs.isSubset(of: originalIDs) else { return false }
        list.title = value.title
        list.emoji = value.emoji
        list.category = value.category
        list.accent = value.accent
        let removed = originalIDs.subtracting(newIDs)
        let oldPhotos = list.items.filter { removed.contains($0.id) }.compactMap(\.photo)
        if list.status == .done {
            // Ignore form reseeding; only a new ranking assigns a new seed order.
            let originalItems = list.items
            list.items = value.items.map { item in
                var updated = item
                updated.seed = originalItems.first { $0.id == item.id }!.seed
                return updated
            }
            if let cuts = list.tierCuts {
                var adjusted = cuts
                for index in list.visibleOrder.indices.reversed() where removed.contains(list.visibleOrder[index]) {
                    adjusted = tierCutsAfterRemoval(adjusted, position: index + 1) ?? tierCounts(list.visibleOrder.count - removed.count)
                }
                list.tierCuts = adjusted
            }
            list.order.removeAll { removed.contains($0) }
            list.manualOrder?.removeAll { removed.contains($0) }
            if list.manualOrder == list.order { list.manualOrder = nil }
            for index in list.duels.indices where removed.contains(list.duels[index].aId) || removed.contains(list.duels[index].bId) {
                list.duels[index].voided = true
            }
            if list.activeItems.count < 2 {
                list.status = .draft
                list.order = []
                list.manualOrder = nil
                list.tierCuts = nil
                list.phase = nil
                list.pending = []
                list.above = nil
                list.completedAt = nil
                list.revealSeen = false
            }
        } else {
            guard newIDs == originalIDs else { return false }
        }
        list.updatedAt = timestamp()
        candidate.lists[index] = list
        guard await commit(candidate) else { return false }
        for key in oldPhotos { await discardPhotoIfUnreferenced(key) }
        return true
    }
}
