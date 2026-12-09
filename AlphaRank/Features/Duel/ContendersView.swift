import SwiftUI

struct ContendersView: View {
    let list: RankList
    let photos: PhotoStore
    let completed: Int
    let total: Int
    let onClose: () -> Void
    @Environment(\.locale) private var locale
    var body: some View {
        let result = contendersSoFar(items: list.activeItems, duels: list.currentPhaseDuels, estimatedTotal: total)
        RankSheet {
            VStack(alignment: .leading, spacing: Spacing.sp4) {
                Text("Contenders so far").rankFont(.h1)
                Button(action: onClose) {
                    RankProgress(completed: completed, total: total)
                        .frame(minHeight: 44).contentShape(Rectangle())
                }.buttonStyle(.plain)
                Text(verbatim: String(format: RankCopy.localized("contenders.remaining", locale: locale), locale: locale, result.remaining))
                    .rankFont(.body).foregroundStyle(Palette.ink2)
                if let top = result.top {
                    ForEach(Array(top.enumerated()), id: \.offset) { index, contender in
                        if let item = list.items.first(where: { $0.id == contender.id }) {
                            RankCard {
                                HStack(spacing: Spacing.sp3) {
                                    Text(verbatim: "\(index+1)").rankFont(.h2).foregroundStyle(Palette.ink2)
                                    ItemGlyph(item: item, size: 44, photos: photos)
                                    Text(verbatim: item.name).rankFont(.h3)
                                    Spacer()
                                    Text(verbatim: contender.score.formatted(.number.precision(.fractionLength(0...1)).locale(locale)))
                                        .rankFont(.h2).foregroundStyle(Palette.gold)
                                }
                            }
                        }
                    }
                } else {
                    RankCard {
                        Text("The bracket is still forming").rankFont(.body).foregroundStyle(Palette.ink2)
                    }
                }
                Button("Done", action: onClose).buttonStyle(RankButtonStyle(kind: .secondary))
            }
        }
    }
}
