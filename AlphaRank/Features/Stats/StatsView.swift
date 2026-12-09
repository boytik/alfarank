import SwiftUI

struct StatsView: View {
    let store: AppStore
    let id: ID
    let onRestart: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicType
    
    var body: some View {
        if let list = store.list(id) {
            let stats = listStats(list)
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.sp4) {
                    Text(verbatim: list.title).rankFont(.h1)
                    if stats.duels == 0 {
                        RankCard { Text("Finish your first ranking to see stats").rankFont(.body).foregroundStyle(Palette.ink2) }
                    } else {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.sp3, alignment: .top), count: dynamicType.isAccessibilitySize ? 1 : 2), spacing: Spacing.sp3) {
                            if let change = stats.biggestUpset { movement("Biggest upset", change: change, list: list, positive: true) }
                            if let change = stats.biggestFall { movement("Biggest fall", change: change, list: list, positive: false) }
                            if let duel = stats.hardestCall { decision("Hardest call", duel: duel, list: list) }
                            if let duel = stats.fastestPick { decision("Fastest pick", duel: duel, list: list) }
                            metric("Seed accuracy", value: stats.seedAccuracy.formatted(.percent.precision(.fractionLength(0)).locale(locale)), symbol: "arrow.up.arrow.down")
                            metric("Champion's record", value: "\(stats.championRecord.wins)–\(stats.championRecord.losses)–\(stats.championRecord.ties)", symbol: "crown.fill",
                                   detail: list.order.first.flatMap { id in list.items.first { $0.id == id }?.name })
                            metric("Duels", value: stats.duels.formatted(.number.locale(locale)), symbol: "bolt.fill")
                            metric("Ties", value: stats.ties.formatted(.number.locale(locale)), symbol: "equal.circle")
                            metric("Undos", value: stats.undos.formatted(.number.locale(locale)), symbol: "arrow.uturn.backward")
                            metric("Time spent", value: duration(stats.timeMs), symbol: "clock")
                        }
                    }
                }.padding(Spacing.sp4).frame(maxWidth: 520).frame(maxWidth: .infinity)
            }.background(ArenaBackground()).navigationTitle("Statistics")
                .navigationBarTitleDisplayMode(.inline)
        } else { StateRecoveryView(store: store, restart: onRestart) }
    }
    private func metric(_ title: LocalizedStringKey, value: String, symbol: String, detail: String? = nil, color: Color = Palette.redText) -> some View {
        RankCard {
            VStack(alignment: .leading, spacing: Spacing.sp2) {
                Image(systemName: symbol).rankFont(.h2).foregroundStyle(color).accessibilityHidden(true)
                Text(title).rankFont(.small).foregroundStyle(Palette.ink2)
                Text(verbatim: value).rankFont(.h2).monospacedDigit().fixedSize(horizontal: false, vertical: true)
                if let detail { Text(verbatim: detail).rankFont(.small).foregroundStyle(Palette.ink2) }
            }
        }.accessibilityElement(children: .combine)
    }
    private func movement(_ title: LocalizedStringKey, change: PositionChange, list: RankList, positive: Bool) -> some View {
        metric(title, value: "\(positive ? "↑" : "↓")\(abs(change.difference))  #\(change.seed) → #\(change.position)",
               symbol: positive ? "arrow.up.right" : "arrow.down.right", detail: list.items.first { $0.id == change.itemID }?.name,
               color: positive ? Palette.success : Palette.redText)
    }
    private func decision(_ title: LocalizedStringKey, duel: Duel, list: RankList) -> some View {
        let names = [duel.aId,duel.bId].compactMap { id in list.items.first { $0.id == id }?.name }
        return metric(title, value: duration(duel.decisionMs), symbol: "stopwatch", detail: names.joined(separator: " · "))
    }
    private func duration(_ ms: Int) -> String {
        let seconds = Double(ms) / 1000
        if seconds < 60 {
            return seconds.formatted(.number.precision(.fractionLength(1)).locale(locale)) + " " + RankCopy.localized("sec", locale: locale)
        }
        return String(format: RankCopy.localized("duel.durationMinutes", locale: locale), locale: locale, Int(seconds / 60))
    }
}
