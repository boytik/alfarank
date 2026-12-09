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
