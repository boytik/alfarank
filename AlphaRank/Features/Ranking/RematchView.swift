import SwiftUI

struct RematchView: View {
    let store: AppStore
    let listID: ID
    let itemID: ID
    let onOutcome: (RematchOutcome) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var opponent: ID?
    @State private var confirmManual = false
    @State private var replaceManual = false
    @State private var busy = false
    @State private var shownAt = Date()

    var body: some View {
        RankSheet {
            if let list = store.list(listID), let item = list.items.first(where: { $0.id == itemID }) {
                let others = list.visibleOrder.filter { $0 != itemID }.compactMap { id in list.items.first { $0.id == id } }
                VStack(spacing: Spacing.sp4) {
                    Text("Run it back").rankFont(.h1)
                    Picker("Choose opponent", selection: $opponent) {
                        ForEach(others) { item in Text(verbatim: item.name).tag(Optional(item.id)) }
                    }.frame(minHeight: 44)
                    if let rival = others.first(where: { $0.id == opponent }) {
                        card(item, color: Palette.red)
                        Text(verbatim: "VS").rankFont(.h3)
                        card(rival, color: Palette.blue)
                        Button("Too close") { choose(nil) }.buttonStyle(RankButtonStyle(kind: .secondary))
                    }
                    Button("Cancel") { dismiss() }.buttonStyle(RankButtonStyle(kind: .ghost))
                }.disabled(busy)
                    .task {
                        if opponent == nil, let index = list.visibleOrder.firstIndex(of: itemID) {
                            opponent = index > 0 ? list.visibleOrder[index-1] : others.first?.id
                        }
                        if list.manualOrder != nil { confirmManual = true }
                    }
                    .onChange(of: opponent) { _, _ in shownAt = Date() }
                    .alert("Manual arrangement will be replaced by the duels' result.", isPresented: $confirmManual) {
                        Button("Continue") { replaceManual = true }
                        Button("Cancel", role: .cancel) { dismiss() }
                    }
            }
        }.interactiveDismissDisabled(busy)
    }
    private func card(_ item: Item, color: Color) -> some View {
        Button { choose(item.id) } label: {
            RankCard {
                HStack(spacing: Spacing.sp3) {
                    ItemGlyph(item: item, size: 64, photos: store.photos)
                    Text(verbatim: item.name).rankFont(.h2)
                }.frame(minHeight: 72)
            }.overlay(RoundedRectangle(cornerRadius: Radius.md).strokeBorder(color, lineWidth: 2))
        }.buttonStyle(.plain).accessibilityIdentifier("rematchPick-" + item.id)
    }
    private func choose(_ winner: ID?) {
        guard !busy, let opponent else { return }
        busy = true
        Task {
            let outcome = await store.runRematch(listID, item: itemID, opponent: opponent, winner: winner,
                                                  decisionMs: Int(max(0, Date().timeIntervalSince(shownAt) * 1000)), replaceManual: replaceManual)
            busy = false
            if let outcome { dismiss(); onOutcome(outcome) }
        }
    }
}
