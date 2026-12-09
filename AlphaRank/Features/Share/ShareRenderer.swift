import SwiftUI
import UIKit

enum ShareFormat: String, CaseIterable, Identifiable, Sendable {
    case story, post, square
    var id: Self { self }
    var title: LocalizedStringKey {
        switch self { case .story: "Story"; case .post: "Post"; case .square: "Square" }
    }
    var height: CGFloat { switch self { case .story: 640; case .post: 450; case .square: 360 } }
    var rows: Int { switch self { case .story: 7; case .post: 4; case .square: 3 } }
    var rowHeight: CGFloat { switch self { case .story: 36; case .post: 30; case .square: 25 } }
    var barHeight: CGFloat { switch self { case .story: 72; case .post: 52; case .square: 32 } }
    var podiumHeight: CGFloat { switch self { case .story: 164; case .post: 132; case .square: 102 } }
    var glyphSize: CGFloat { switch self { case .story: 44; case .post: 34; case .square: 24 } }
    var headerHeight: CGFloat { self == .story ? 52 : 42 }
}

@MainActor enum ShareRenderer {
    static func render(list: RankList, format: ShareFormat, photos: PhotoStore, locale: Locale) async -> UIImage? {
        var images: [ID: UIImage] = [:]
        let visible = list.visibleOrder.prefix(3 + format.rows)
        for id in visible {
            if let item = list.items.first(where: { $0.id == id }), let key = item.photo,
               let data = try? await photos.get(key), let image = UIImage(data: data) { images[id] = image }
        }
        let content = ShareCard(list: list, format: format, images: images, locale: locale)
            .environment(\.colorScheme, .dark)
            .environment(\.locale, locale)
            .environment(\.dynamicTypeSize, .large)
            .frame(width: 360, height: format.height)
        let renderer = ImageRenderer(content: content)
        renderer.proposedSize = ProposedViewSize(width: 360, height: format.height)
        renderer.scale = 3
        renderer.isOpaque = true
        return renderer.uiImage
    }
    static func text(list: RankList, locale: Locale) -> String {
        let head = RankCopy.localized("share.textTitle", locale: locale) + " · " + list.emoji + " " + list.title
        let rows = list.visibleOrder.enumerated().compactMap { index, id -> String? in
            guard let item = list.items.first(where: { $0.id == id }) else { return nil }
            return (index == 0 ? "👑 " : "") + "\(index + 1). " + item.name
        }
        return ([head, ""] + rows + ["", RankCopy.localized("Ranked with Alpha Rank", locale: locale)]).joined(separator: "\n")
    }
}

private struct ShareCard: View {
    let list: RankList
    let format: ShareFormat
    let images: [ID: UIImage]
    let locale: Locale
    private var ranked: [Item] { list.visibleOrder.compactMap { id in list.items.first { $0.id == id } } }
    private var cuts: [Int] { list.tierCuts ?? tierCounts(ranked.count) }

    var body: some View {
        VStack(spacing: Spacing.sp2) {
            HStack(spacing: Spacing.sp2) {
                Text(verbatim: list.emoji.isEmpty ? list.category.emoji : list.emoji).rankFont(.h1)
                Text(verbatim: list.title).rankFont(format == .story ? .h1 : .h2)
                    .lineLimit(2).minimumScaleFactor(0.75).truncationMode(.tail)
                Spacer(minLength: 0)
            }.frame(height: format.headerHeight)
            HStack(alignment: .bottom, spacing: Spacing.sp2) {
                ForEach([1,0,2].filter { ranked.indices.contains($0) }, id: \.self) { index in
                    podium(ranked[index], index: index)
                }
            }.frame(height: format.podiumHeight, alignment: .bottom)
            VStack(spacing: Spacing.sp1) {
            ForEach(Array(ranked.dropFirst(3).prefix(format.rows).enumerated()), id: \.element.id) { offset, item in
                HStack(spacing: Spacing.sp2) {
                    Rectangle().fill((tierOf(position: offset+4, cuts: cuts) ?? .c).color).frame(width: Spacing.sp1)
                    Text(verbatim: "\(offset+4).").rankFont(.small).monospacedDigit().frame(width: 24)
                    glyph(item, size: format == .story ? 26 : 20)
                    Text(verbatim: item.name).rankFont(.small).lineLimit(1).truncationMode(.tail)
                    Spacer(minLength: 0)
                }.frame(height: format.rowHeight)
                    .background(Palette.surface.opacity(0.6), in: RoundedRectangle(cornerRadius: Radius.sm))
            }
            }
            if ranked.count > format.rows + 3 {
                Text(verbatim: String(format: RankCopy.localized("share.more", locale: locale), locale: locale, ranked.count - format.rows - 3)).rankFont(.micro)
                    .foregroundStyle(Palette.ink2).frame(height: 16)
            }
            Spacer(minLength: 0)
            VStack(spacing: Spacing.sp1) {
                Text(verbatim: String(format: RankCopy.localized("share.duels", locale: locale), locale: locale, list.duels.filter { !$0.voided }.count))
                    .rankFont(.micro)
                Text("Alpha Rank").rankFont(.h3).foregroundStyle(Palette.gold)
            }.frame(height: 40)
        }.padding(Spacing.sp3)
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                LinearGradient(colors: [list.accent.color.opacity(0.25), Palette.bg], startPoint: .top, endPoint: .bottom)
                    .background(Palette.bg)
            }
    }
    private func glyph(_ item: Item, size: CGFloat) -> some View {
        Group {
            if let image = images[item.id] {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Text(verbatim: item.emoji ?? String(item.name.prefix(1)).uppercased()).font(.system(size: size * 0.7, weight: .heavy))
            }
        }.frame(width: size, height: size).clipShape(RoundedRectangle(cornerRadius: Radius.sm))
    }
    private func podium(_ item: Item, index: Int) -> some View {
        VStack(spacing: Spacing.sp1) {
            if index == 0 { Image(systemName: "crown.fill").font(.system(size: 14)).foregroundStyle(Palette.gold) }
            glyph(item, size: format.glyphSize)
            Text(verbatim: item.name).rankFont(.micro).lineLimit(1).minimumScaleFactor(0.75).truncationMode(.tail)
            Text(verbatim: "\(index+1)").rankFont(.h3).foregroundStyle(index == 0 ? Palette.onGold : Palette.onAccent)
                .frame(maxWidth: .infinity)
                .frame(height: format.barHeight * [1, 0.76, 0.61][index])
                .background([Palette.gold, Palette.blue, Palette.red][index], in: RoundedRectangle(cornerRadius: Radius.sm))
        }.frame(maxWidth: .infinity)
    }
}
