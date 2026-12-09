import SwiftUI
import UIKit

extension CategoryId {
    var title: LocalizedStringKey {
        switch self {
        case .food: "Food"
        case .movies: "Movies & TV"
        case .music: "Music"
        case .games: "Games"
        case .sports: "Sports"
        case .animals: "Animals"
        case .travel: "Travel"
        case .lifestyle: "Lifestyle"
        case .other: "Other"
        }
    }
    var emoji: String {
        switch self {
        case .food: "🍔"
        case .movies: "🎬"
        case .music: "🎵"
        case .games: "🎮"
        case .sports: "⚽"
        case .animals: "🐶"
        case .travel: "✈️"
        case .lifestyle, .other: "✨"
        }
    }
}
extension AccentId {
    var color: Color {
        switch self {
        case .red: Palette.red
        case .blue: Palette.blue
        case .gold: Palette.gold
        case .green: Palette.success
        case .slate: Palette.slate
        case .ink: Palette.ink
        }
    }
    var contrastingColor: Color {
        switch self {
        case .gold: Palette.onGold
        case .ink: Palette.surface
        default: Palette.onAccent
        }
    }
    var title: LocalizedStringKey {
        switch self {
        case .red: "Red"
        case .blue: "Blue"
        case .gold: "Gold"
        case .green: "Green"
        case .slate: "Slate"
        case .ink: "Ink"
        }
    }
}
enum RankCopy {
    /// The system language can differ from the explicit in-app locale.
    /// Resolve through that localization's bundle before applying format rules.
    static func localized(_ key:String,locale:Locale)->String {
        let language=locale.language.languageCode?.identifier == "ru" ? "ru" : "en"
        if let path=Bundle.main.path(forResource:language,ofType:"lproj"),let bundle=Bundle(path:path) {
            return bundle.localizedString(forKey:key,value:nil,table:nil)
        }
        return Bundle.main.localizedString(forKey:key,value:nil,table:nil)
    }
    static func itemCount(_ count: Int, locale: Locale) -> String {
        String(format: localized("items.count",locale:locale), locale: locale, count)
    }
    static func editorCount(_ count: Int, locale: Locale) -> String {
        String(format: localized("items.editorCount",locale:locale), locale: locale, count)
    }
    static func estimate(items: Int, duels: Int, locale: Locale) -> String {
        String(format: localized("items.estimate",locale:locale), locale: locale, items, duels)
    }
    static func duplicates(_ count: Int, locale: Locale) -> String {
        String(format: localized("items.duplicates",locale:locale), locale: locale, count)
    }
}

struct ItemGlyph: View {
    let item: Item
    let size: CGFloat
    var photos: PhotoStore? = nil
    @State private var image: UIImage?
    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
                    .frame(width: size, height: size).clipShape(RoundedRectangle(cornerRadius: Radius.sm))
            } else {
                Text(verbatim:item.emoji.flatMap { $0.isEmpty ? nil : $0 } ?? String(item.name.prefix(1)).uppercased())
                    .font(.system(size:size,weight:.heavy).width(.condensed))
                    .foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityHidden(true)
        .task(id: item.photo) {
            image = nil
            if let key = item.photo, let photos, let data = try? await photos.get(key), !Task.isCancelled {
                image = UIImage(data: data)
            }
        }
    }
}
extension RankCopy {
    static func continueProgress(_ completed:Int,total:Int,locale:Locale) -> String {
        String(format:localized("duel.continueProgress",locale:locale),locale:locale,completed,total)
    }
    static func timeEstimate(duels:Int,locale:Locale) -> String {
        let seconds=duels*4
        if seconds<60 { return String(format:localized("duel.estimatedSeconds",locale:locale),locale:locale,max(1,seconds)) }
        return String(format:localized("duel.estimatedMinutes",locale:locale),locale:locale,max(1,Int((Double(seconds)/60).rounded())))
    }
}
extension RankCopy {
    static func round(_ name:RoundName,locale:Locale)->String {
        switch name {
        case .roundOf(let n): String(format:localized("duel.roundOf",locale:locale),locale:locale,n)
        case .quarterfinals: localized("Quarterfinals",locale:locale)
        case .semifinals: localized("Semifinals",locale:locale)
        case .final: localized("Final",locale:locale)
        case .numbered(let round,let total): String(format:localized("duel.numberedRound",locale:locale),locale:locale,round,total)
        }
    }
    static func pickHint(_ name:String,locale:Locale)->String {
        String(format:localized("duel.pickHint",locale:locale),locale:locale,name)
    }
}
extension RankCopy {
    static func rankingSummary(items:Int,duels:Int,timeMs:Int,locale:Locale)->String {
        let seconds=max(0,timeMs/1000)
        let time=seconds>=60
        ? String(format:localized("duel.durationMinutes",locale:locale),locale:locale,max(1,seconds/60))
        : String(format:localized("duel.durationSeconds",locale:locale),locale:locale,seconds)
        return String(format:localized("ranking.summary",locale:locale),locale:locale,items,duels,time)
    }
    static func tierCount(_ tier:Tier,count:Int,locale:Locale)->String {
        String(format:localized("ranking.tierCount",locale:locale),locale:locale,tier.rawValue,count)
    }
    static func rankRow(_ position:Int,name:String,tier:Tier,locale:Locale)->String {
        String(format:localized("ranking.row",locale:locale),locale:locale,position,name,tier.rawValue)
    }
}
extension RankCopy {
    static func slotEstimate(_ count:Int,locale:Locale)->String {
        String(format:localized("insertion.estimate",locale:locale),locale:locale,count)
    }
    static func whereBelongs(_ name:String,locale:Locale)->String {
        String(format:localized("insertion.whereBelongs",locale:locale),locale:locale,name)
    }
    static func landed(_ name:String,position:Int,locale:Locale)->String {
        String(format:localized("insertion.landed",locale:locale),locale:locale,name,position)
    }
    static func placed(_ count:Int,locale:Locale)->String {
        String(format:localized("insertion.placed",locale:locale),locale:locale,count)
    }
}
