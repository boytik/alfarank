import SwiftUI

enum Route: Hashable {
    case onboarding, newList, edit(String), templates, start(String), duel(String), reveal(String)
    case ranking(String), stats(String), share(String), compare(String), comparison(String, String)
    case challenge(String), result(String), champions, profile, settings
    var title: LocalizedStringKey {
        switch self {
        case .onboarding: "Onboarding"
        case .newList: "New list"
        case .edit: "Edit list"
        case .templates: "Templates"
        case .start: "Before duels"
        case .duel: "Duel"
        case .reveal: "Alpha reveal"
        case .ranking: "Ranking"
        case .stats: "Statistics"
        case .share: "Share"
        case .compare, .comparison, .result: "Compare"
        case .challenge: "Accept challenge"
        case .champions: "Clash of Champions"
        case .profile: "Profile"
        case .settings: "Settings"
        }
    }
    var next: [Route] {
        switch self {
        case .newList, .edit: [.start("preview")]
        case .templates: [.newList]
        case .start(let id): [.duel(id)]
        case .duel(let id): [.reveal(id)]
        case .reveal(let id): [.ranking(id)]
        case .ranking(let id): [.edit(id), .stats(id), .share(id), .compare(id)]
        case .compare(let id): [.comparison(id, "other")]
        case .champions: [.start("champions")]
        case .onboarding, .challenge: [.newList]
        default: []
        }
    }
    init?(url: URL) {
        guard url.scheme == "alpharank" else { return nil }
        let code = String(url.path.dropFirst())
        guard !code.isEmpty else { return nil }
        switch url.host { case "c": self = .challenge(code); case "r": self = .result(code); default: return nil }
    }
}
