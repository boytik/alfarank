import Foundation

enum LibraryFilter: String, CaseIterable, Sendable {
    case all, progress, done, drafts, archived
    func includes(_ status: ListStatus) -> Bool {
        switch self {
        case .all: status != .archived
        case .progress: status == .ranking
        case .done: status == .done
        case .drafts: status == .draft
        case .archived: status == .archived
        }
    }
}
enum LibrarySort: String, CaseIterable, Sendable { case recent, alphabetic, itemCount }

extension AppStore {
    func library(query: String = "", filter: LibraryFilter = .all, category: CategoryId? = nil, sort: LibrarySort = .recent) -> [RankList] {
        let search = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return data.lists.filter { list in
            filter.includes(list.status) &&
            (category == nil || list.category == category) &&
            (search.isEmpty || list.title.localizedCaseInsensitiveContains(search) ||
                list.items.contains { $0.name.localizedCaseInsensitiveContains(search) })
        }.sorted { a, b in
            if a.pinned != b.pinned { return a.pinned }
            switch sort {
            case .recent: break
            case .alphabetic:
                let comparison = a.title.localizedCaseInsensitiveCompare(b.title)
                if comparison != .orderedSame { return comparison == .orderedAscending }
            case .itemCount:
                if a.activeItems.count != b.activeItems.count { return a.activeItems.count > b.activeItems.count }
            }
            if a.updatedAt != b.updatedAt { return a.updatedAt > b.updatedAt }
            return a.id < b.id
        }
    }
    func togglePin(_ id: ID) async -> Bool {
        guard let index = data.lists.firstIndex(where: { $0.id == id }) else { return false }
        var candidate = data
        candidate.lists[index].pinned.toggle()
        return await commit(candidate)
    }
}

extension AppStore {
    func duplicateList(_ id: ID, title: String) async -> ID? {
        guard let original = list(id) else { return nil }
        var copy = RankList(title: String(title.prefix(60)), emoji: original.emoji, category: original.category, accent: original.accent, source: original.source)
        copy.items = original.items.enumerated().map { index, item in
            Item(name: item.name, emoji: item.emoji, photo: item.photo, seed: index + 1)
        }
        var candidate = data
        candidate.lists.append(copy)
        return await commit(candidate) ? copy.id : nil
    }

    func archiveList(_ id: ID, archived: Bool) async -> Bool {
        guard let index = data.lists.firstIndex(where: { $0.id == id }) else { return false }
        var candidate = data
        var list = candidate.lists[index]
        if archived {
            guard list.status != .archived else { return false }
            list.status = .archived
        } else {
            guard list.status == .archived else { return false }
            list.status = list.phase != nil ? .ranking : list.order.isEmpty ? .draft : .done
        }
        candidate.lists[index] = list
        return await commit(candidate)
    }

    func deleteForUndo(_ id: ID) async -> Bool {
        guard let removed = list(id) else { return false }
        var candidate = data
        candidate.lists.removeAll { $0.id == id }
        guard await commit(candidate) else { return false }
        let previous = pendingDeletion
        deletionTask?.cancel()
        pendingDeletion = removed
        if let previous {
            for key in previous.items.compactMap(\.photo) { await discardPhotoIfUnreferenced(key) }
        }
        deletionTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(5)) } catch { return }
            await self?.expireDeletion(id)
        }
        return true
    }
    func restoreDeletion() async -> Bool {
        guard let removed = pendingDeletion else { return false }
        deletionTask?.cancel()
        var candidate = data
        candidate.lists.append(removed)
        guard await commit(candidate) else {
            deletionTask = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(5)) } catch { return }
                await self?.expireDeletion(removed.id)
            }
            return false
        }
        pendingDeletion = nil
        return true
    }
    func expireDeletion(_ id: ID) async {
        guard let removed = pendingDeletion, removed.id == id else { return }
        pendingDeletion = nil
        deletionTask?.cancel()
        deletionTask = nil
        for key in removed.items.compactMap(\.photo) { await discardPhotoIfUnreferenced(key) }
    }
}
