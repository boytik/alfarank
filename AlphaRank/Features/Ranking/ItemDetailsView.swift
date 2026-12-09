import SwiftUI

struct ItemDetailsView: View {
    let store: AppStore
    let listID: ID
    let itemID: ID
    let onClose: () -> Void
    let onDraft: () -> Void
    let onRematch: (RematchOutcome) -> Void
    @Environment(\.locale) private var locale
    @State private var rename = false
    @State private var name = ""
    @State private var confirmDelete = false
    @State private var confirmExclude = false
    @State private var invalidName = false
    @State private var busy = false
    @State private var rematch = false

    var body: some View {
        RankSheet {
            if let list = store.list(listID), let item = list.items.first(where: { $0.id == itemID }) {
                let position = list.visibleOrder.firstIndex(of: itemID).map { $0 + 1 }
                let tally = records(list.duels)[itemID, default: Record()]
                let relations = itemRelations(itemID, in: list)
                VStack(spacing: Spacing.sp4) {
                    ItemGlyph(item: item, size: 96, photos: store.photos)
                    Text(verbatim: item.name).rankFont(.display).multilineTextAlignment(.center)
                    if let position, let tier = store.rankTier(list, position: position) {
                        HStack {
                            Text(verbatim: "#\(position)").rankFont(.h2)
                            TierBadge(tier: tier)
                        }
                        if list.completedAt.map({ item.createdAt <= $0 }) ?? true {
                            let change = item.seed - position
                            Text(verbatim: String(format: RankCopy.localized("item.journey", locale: locale), locale: locale, item.seed, position,
                                                change == 0 ? "—" : change > 0 ? "↑\(change)" : "↓\(-change)"))
                                .rankFont(.small).foregroundStyle(Palette.ink2)
                        }
                    } else { Text("Not rated").rankFont(.h3) }
                    HStack(spacing: Spacing.sp3) {
                        score("Wins", tally.wins)
                        score("Losses", tally.losses)
                        score("Ties", tally.ties)
                    }
                    opponents("Beat", ids: relations.beat, list: list)
                    opponents("Lost to", ids: relations.lost, list: list)
                    opponents("Too close", ids: relations.tied, list: list)
                    if position != nil && list.goal == .full && list.visibleOrder.count > 1 {
                        Button("Run it back") { rematch = true }.buttonStyle(RankButtonStyle()).accessibilityIdentifier("runItBack")
                    }
                    Button("Rename") { name = item.name; rename = true }.buttonStyle(RankButtonStyle(kind: .secondary))
                    if !item.unranked {
                        Button("Don't know this one") { confirmExclude = true }.buttonStyle(RankButtonStyle(kind: .secondary))
                    }
                    Button("Delete item", role: .destructive) { confirmDelete = true }.buttonStyle(RankButtonStyle(kind: .ghost))
                    Button("Done", action: onClose).buttonStyle(RankButtonStyle(kind: .secondary))
                }.disabled(busy)
                    .sheet(isPresented: $rematch) {
                        RematchView(store: store, listID: listID, itemID: itemID) { outcome in
                            rematch = false; onClose(); onRematch(outcome)
                        }
                    }
                    .alert("Rename", isPresented: $rename) {
                        TextField("Item name", text: $name)
                        Button("Save") {
                            perform {
                                let valid = await store.renameRankedItem(listID, itemID: itemID, name: name)
                                if !valid { invalidName = true }
                                return valid
                            }
                        }
                        Button("Cancel", role: .cancel) {}
                    }
                    .alert("Item names must be unique and non-empty.", isPresented: $invalidName) { Button("OK", role: .cancel) {} }
                    .confirmationDialog("Delete item?", isPresented: $confirmDelete) {
                        Button("Delete", role: .destructive) { perform(close: true) { await store.deleteRankedItem(listID, itemID: itemID) } }
                        Button("Cancel", role: .cancel) {}
                    }
                    .confirmationDialog("Don't know this one", isPresented: $confirmExclude) {
                        Button("Exclude item", role: .destructive) { perform(close: true) { await store.excludeRankedItem(listID, itemID: itemID) } }
                        Button("Cancel", role: .cancel) {}
                    }
            } else { StateRecoveryView(store: store, restart: onClose) }
        }
    }
    private func score(_ label: LocalizedStringKey, _ value: Int) -> some View {
        VStack { Text(verbatim: value.formatted(.number.locale(locale))).rankFont(.h2); Text(label).rankFont(.small).foregroundStyle(Palette.ink2) }
            .frame(maxWidth: .infinity)
    }
    private func opponents(_ title: LocalizedStringKey, ids: [ID], list: RankList) -> some View {
        RankCard {
            VStack(alignment: .leading, spacing: Spacing.sp2) {
                Text(title).rankFont(.h3)
                if ids.isEmpty { Text(verbatim: "—").foregroundStyle(Palette.ink2) }
                ForEach(Array(ids.enumerated()), id: \.offset) { _, id in
                    if let item = list.items.first(where: { $0.id == id }) {
                        HStack {
                            ItemGlyph(item: item, size: 24, photos: store.photos)
                            Text(verbatim: item.name).rankFont(.body)
                        }
                    }
                }
            }
        }
    }
    private func perform(close: Bool = false, _ action: @escaping @MainActor () async -> Bool) {
        busy = true
        Task {
            let saved = await action()
            busy = false
            if saved && close {
                onClose()
                if store.list(listID)?.status == .draft { onDraft() }
            }
        }
    }
}
