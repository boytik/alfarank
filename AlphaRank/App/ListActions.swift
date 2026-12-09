import Foundation

struct DraftEdit: Equatable, Sendable {
    var title: String
    var emoji: String
    var category: CategoryId
    var accent: AccentId
    var items: [Item]
}
struct DraftNormalization: Equatable, Sendable {
    var edit: DraftEdit
    var duplicatesSkipped: Int
}
func normalizeDraft(_ input: DraftEdit, untitled: String = "Untitled list") -> DraftNormalization {
    var edit = input
    let title = String(edit.title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
    edit.title = title.isEmpty ? untitled : title
    var used = Set<String>()
    var duplicates = 0
    edit.items = edit.items.compactMap { item in
        var normalized = item
        normalized.name = normalizedItemName(item.name)
        guard !normalized.name.isEmpty else { return nil }
        guard used.insert(normalized.name.lowercased()).inserted else { duplicates += 1; return nil }
        return normalized
    }
    edit.items = Array(edit.items.prefix(64))
    for index in edit.items.indices { edit.items[index].seed = index + 1 }
    return DraftNormalization(edit: edit, duplicatesSkipped: duplicates)
}

extension AppStore {
    func list(_ id: ID) -> RankList? { data.lists.first { $0.id == id } }
    func currentPlan(_ id: ID) -> Plan? {
        guard let list = list(id), list.status == .ranking else { return nil }
        return plan(snapshot(list))
    }
    func createDraft(untitled: String = "Untitled list") async -> ID? {
        var candidate = data
        let list = RankList(title: untitled, emoji: "✨", category: .other, accent: data.settings.accent, source: .blank)
        candidate.lists.append(list)
        return await commit(candidate) ? list.id : nil
    }
    /// Synchronize editor text to the in-memory draft with ordinary debounce.
    /// Blank rows stay in the editor, not the persisted list.
    @discardableResult
    func updateDraft(_ id: ID, edit: DraftEdit, untitled: String = "Untitled list") -> DraftNormalization? {
        guard !mutationBusy, let index = data.lists.firstIndex(where: { $0.id == id && $0.status == .draft }) else { return nil }
        let normalized = normalizeDraft(edit, untitled: untitled)
        let value = normalized.edit
        var candidate = data
        candidate.lists[index].title = value.title
        candidate.lists[index].emoji = value.emoji
        candidate.lists[index].category = value.category
        candidate.lists[index].accent = value.accent
        candidate.lists[index].items = value.items
        candidate.lists[index].updatedAt = timestamp()
        stage(candidate)
        return normalized
    }
    func deleteList(_ id: ID) async -> Bool {
        guard let removed = list(id) else { return false }
        var candidate = data
        candidate.lists.removeAll { $0.id == id }
        guard await commit(candidate) else { return false }
        for item in removed.items { if let key = item.photo { await discardPhotoIfUnreferenced(key) } }
        return true
    }
    func startRanking(_ id: ID, restart: Bool = false) async -> Bool {
        guard let index = data.lists.firstIndex(where: { $0.id == id }),
              data.lists[index].activeItems.count >= 2 else { return false }
        let current = data.lists[index]
        guard current.status == .draft || (restart && current.status == .ranking) else { return false }
        var candidate = data
        var list = current
        if restart && list.phase == .insert {
            // Restart the current insertion without disturbing the previous ranking.
            let ids = Set(list.currentPhaseDuels.filter { $0.mode != .rematch }.map(\.id))
            list.duels.removeAll { ids.contains($0.id) }
        } else {
            list.goal = .full
            list.mode = .classic
            list.phase = .rank
            list.status = .ranking
            list.duels = []
            list.order = []
            list.pending = []
            list.above = nil
            list.manualOrder = nil
            list.tierCuts = nil
            list.completedAt = nil
            list.undos = 0
            list.revealSeen = false
            for index in list.items.indices { list.items[index].seed = index + 1 }
        }
        list.updatedAt = timestamp()
        candidate.lists[index] = list
        return await commit(candidate)
    }
    @discardableResult
    func answer(_ id: ID, top: ID, bottom: ID, winner: ID?, decisionMs: Int) async -> Plan? {
        guard !mutationBusy, let index = data.lists.firstIndex(where: { $0.id == id && $0.status == .ranking }),
              case let .ask(ask) = plan(snapshot(data.lists[index])),
              Set([top,bottom]) == Set([ask.aId,ask.bId]),
              winner.map({ $0 == top || $0 == bottom }) ?? ask.allowTie else { return nil }
        var candidate = data
        var list = candidate.lists[index]
        let time = timestamp()
        let value = Duel(aId: top, bId: bottom, winnerId: winner, decisionMs: max(0, decisionMs),
                         mode: .classic, kind: ask.kind, round: ask.round, createdAt: time)
        list.duels.append(value)
        list.updatedAt = time
        accrueDuel(&candidate.profile, at: Date(timeIntervalSince1970: Double(time) / 1000), decisionMs: value.decisionMs, tied: winner == nil)
        let next = plan(snapshot(list))
        let wasRematch = list.phase == .insert && list.above != nil
        var event = AchievementEvent.duel
        if case .done(let done) = next {
            let initial = list.phase == .rank
            if initial {
                list.order = done.order; list.phase = nil; list.pending = []; list.above = nil; list.status = .done
            } else {
                applyInsertionResult(&list, done.order)
            }
            if wasRematch { event = .rematchChanged }
            if initial {
                event = .completed
                list.completedAt = time
                accrueCompletion(&candidate.profile, challenge: list.source == .challenge)
            }
        }
        candidate.lists[index] = list
        let earned = unlockAchievements(&candidate, event: event, at: time)
        guard await commit(candidate) else { return nil }
        presentAchievements(earned)
        return next
    }
    func undo(_ id: ID) async -> Bool {
        guard let index = data.lists.firstIndex(where: { $0.id == id && $0.status == .ranking }),
              let last = data.lists[index].currentPhaseDuels.last, last.mode != .rematch else { return false }
        var candidate = data
        candidate.lists[index].duels.removeAll { $0.id == last.id }
        candidate.lists[index].undos += 1
        candidate.lists[index].updatedAt = timestamp()
        candidate.profile.totals.undos += 1
        return await commit(candidate)
    }
    func timestamp() -> Int64 { Int64(Date().timeIntervalSince1970 * 1000) }
}

extension AppStore {
    func estimateFullDuels(_ count: Int) -> Int { maxDuels(count) }
    func estimatedPhaseDuels(_ list: RankList) -> Int {
        if list.phase == .insert {
            let base = list.order.filter { !list.pending.contains($0) }.count
            return list.pending.indices.reduce(list.above == nil ? 0 : 1) { total, index in
                total + totalRounds(base + index + 1)
            }
        }
        switch list.goal {
        case .full: return maxDuels(list.activeItems.count)
        case .top1: return max(0,list.activeItems.count-1)
        case .podium: return podiumMaxDuels(list.activeItems.count)
        }
    }
}

extension AppStore {
    /// UUIDs seed an unbiased-looking stable orientation for each pair.
    /// It is reconstructed after undo/relaunch, never stored as a queue.
    func displayedPair(_ id:ID, ask:Ask) -> (top:ID,bottom:ID) {
        var hash:UInt32=2_166_136_261
        let key=id+"|"+pairKey(ask.aId,ask.bId)
        for byte in key.utf8 { hash=(hash ^ UInt32(byte)) &* 16_777_619 }
        return hash & 0x8000_0000 == 0 ? (ask.aId,ask.bId) : (ask.bId,ask.aId)
    }
    func roundLabel(_ list:RankList, ask:Ask) -> RoundName {
        roundName(n:list.activeItems.count,round:ask.round,goal:list.goal)
    }
}

extension AppStore {
    func rankTier(_ list:RankList,position:Int)->Tier? {
        tierOf(position:position,cuts:list.tierCuts ?? tierCounts(list.visibleOrder.count))
    }
    func rankTierCounts(_ list:RankList)->[Int] {
        list.tierCuts ?? tierCounts(list.visibleOrder.count)
    }
    func areTied(_ list:RankList,_ a:ID,_ b:ID)->Bool {
        guard let duel=list.duels.last(where:{ !$0.voided && pairKey($0.aId,$0.bId)==pairKey(a,b) }) else { return false }
        return duel.winnerId == nil
    }
    func setManualOrder(_ id:ID,order:[ID]?) async -> Bool {
        guard let index=data.lists.firstIndex(where:{$0.id==id && $0.status == .done}) else { return false }
        let list=data.lists[index]
        if let order {
            guard order.count==list.order.count,Set(order)==Set(list.order) else { return false }
        }
        var candidate=data
        candidate.lists[index].manualOrder = order == list.order ? nil : order
        candidate.lists[index].updatedAt=timestamp()
        return await commit(candidate)
    }
}

extension AppStore {
    func discardPhotoIfUnreferenced(_ key: String) async {
        guard recoveryFiles.isEmpty, !data.lists.contains(where: { $0.items.contains { $0.photo == key } }),
              pendingDeletion?.items.contains(where: { $0.photo == key }) != true else { return }
        try? await photos.remove(key)
    }
}

extension AppStore {
    func markRevealSeen(_ id: ID) async -> Bool {
        guard let index = data.lists.firstIndex(where: { $0.id == id && $0.status == .done && !$0.revealSeen }) else { return false }
        var candidate = data
        candidate.lists[index].revealSeen = true
        return await commit(candidate)
    }
}

extension AppStore {
    func resetCompletedRanking(_ id: ID) async -> Bool {
        guard let index = data.lists.firstIndex(where: { $0.id == id && $0.status == .done }) else { return false }
        var candidate = data
        var list = candidate.lists[index]
        list.status = .draft; list.duels = []; list.order = []; list.manualOrder = nil
        list.tierCuts = nil; list.undos = 0; list.phase = nil; list.pending = []; list.above = nil
        list.completedAt = nil; list.revealSeen = false; list.updatedAt = timestamp()
        for index in list.items.indices { list.items[index].unranked = false; list.items[index].seed = index + 1 }
        candidate.lists[index] = list
        return await commit(candidate)
    }
}

extension AppStore {
    func setTierCuts(_ id: ID, cuts: [Int]?) async -> Bool {
        guard let index = data.lists.firstIndex(where: { $0.id == id && $0.status == .done }) else { return false }
        let list = data.lists[index]
        if let cuts {
            guard cuts.count == 4, cuts[0] >= 1, cuts.allSatisfy({ $0 >= 0 }), cuts.reduce(0,+) == list.visibleOrder.count else { return false }
        }
        var candidate = data
        candidate.lists[index].tierCuts = cuts
        candidate.lists[index].updatedAt = timestamp()
        return await commit(candidate)
    }

    func shiftTierBoundary(_ id: ID, boundary: Int, delta: Int) async -> Bool {
        guard let list = list(id), (1...3).contains(boundary), delta != 0 else { return false }
        var cuts = rankTierCounts(list)
        let previous = boundary - 1
        let minimum = previous == 0 ? 1 : 0
        let shift = min(cuts[boundary], max(minimum - cuts[previous], delta))
        guard shift != 0 else { return false }
        cuts[previous] += shift
        cuts[boundary] -= shift
        return await setTierCuts(id, cuts: cuts)
    }
}
