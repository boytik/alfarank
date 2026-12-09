import SwiftUI

struct RankPodium: View {
    let items: [Item]
    let photos: PhotoStore
    var stage: Int = 5
    @Environment(\.dynamicTypeSize) private var dynamicType
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    
    var body: some View {
        Group {
            if dynamicType.isAccessibilitySize {
                VStack(spacing: Spacing.sp3) { ForEach(items.indices.prefix(3), id: \.self) { place($0) } }
            } else {
                HStack(alignment: .bottom, spacing: Spacing.sp2) {
                    ForEach([1,0,2].filter { items.indices.contains($0) }, id: \.self) { place($0) }
                }
            }
        }.animation(reducedMotion ? .easeIn(duration: 0.4) : .spring(response: 0.5, dampingFraction: 0.72), value: stage)
    }
    private func place(_ index: Int) -> some View {
        let item = items[index]
        let visible = stage >= [3,1,2][index]
        let color = [Palette.gold, Palette.blue, Palette.red][index]
        return VStack(spacing: Spacing.sp2) {
            if index == 0 {
                Image(systemName: "crown.fill").rankFont(.h1).foregroundStyle(Palette.gold)
                    .opacity(stage >= 4 ? 1 : 0).offset(y: stage >= 4 || reducedMotion ? 0 : -Spacing.sp6)
                    .accessibilityHidden(true)
            }
            ItemGlyph(item: item, size: index == 0 ? 56 : 44, photos: photos)
            Text(verbatim: item.name).rankFont(.small).multilineTextAlignment(.center)
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
            Text(verbatim: String(index + 1)).rankFont(.h2).monospacedDigit()
                .foregroundStyle(index == 0 ? Palette.onGold : Palette.onAccent)
                .frame(maxWidth: .infinity, minHeight: [84,64,52][index])
                .background(color, in: RoundedRectangle(cornerRadius: Radius.sm))
        }.frame(maxWidth: .infinity)
            .opacity(visible ? 1 : 0)
            .offset(y: visible || reducedMotion ? 0 : Spacing.sp7)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("podium-\(index + 1)")
            .accessibilityHidden(!visible)
    }
}
