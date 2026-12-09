import SwiftUI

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
    static func itemCount(_ count: Int, locale: Locale) -> String {
        String(format: String(localized: "items.count", locale: locale), locale: locale, count)
    }
    static func editorCount(_ count: Int, locale: Locale) -> String {
        String(format: String(localized: "items.editorCount", locale: locale), locale: locale, count)
    }
    static func estimate(items: Int, duels: Int, locale: Locale) -> String {
        String(format: String(localized: "items.estimate", locale: locale), locale: locale, items, duels)
    }
    static func duplicates(_ count: Int, locale: Locale) -> String {
        String(format: String(localized: "items.duplicates", locale: locale), locale: locale, count)
    }
}
