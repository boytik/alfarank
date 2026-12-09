import SwiftUI

extension AchievementID {
    var title: LocalizedStringKey {
        switch self {
        case .firstDuel: "First Duel"
        case .firstAlpha: "Crowned"
        case .noRegrets: "No Regrets"
        case .photoFinish: "Photo Finish"
        case .runItBack: "Run It Back"
        case .underdog: "Upset Alert"
        case .trueToSeed: "True to Seed"
        case .bigBracket: "Big Bracket"
        case .rankingMachine: "Ranking Machine"
        case .duelist: "500 Duels"
        case .onARoll: "On a Roll"
        case .yourTurn: "Your Turn"
        case .challengeAccepted: "Challenge Accepted"
        case .twinTaste: "Twin Taste"
        case .clash: "Alpha of Alphas"
        case .blitzChampion: "Blitz Champion"
        }
    }
    var symbol: String {
        switch self {
        case .firstDuel: "bolt.fill"
        case .firstAlpha: "crown.fill"
        case .noRegrets: "checkmark.seal.fill"
        case .photoFinish: "equal.circle.fill"
        case .runItBack: "arrow.clockwise"
        case .underdog: "arrow.up.right"
        case .trueToSeed: "target"
        case .bigBracket: "list.number"
        case .rankingMachine: "square.stack.fill"
        case .duelist: "500.circle.fill"
        case .onARoll: "flame.fill"
        case .yourTurn: "paperplane.fill"
        case .challengeAccepted: "flag.checkered"
        case .twinTaste: "person.2.fill"
        case .clash: "trophy.fill"
        case .blitzChampion: "timer"
        }
    }
}
struct AchievementsView: View {
    let profile: Profile
    @Environment(\.dynamicTypeSize) private var dynamicType
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sp3) {
            Text("Achievements").rankFont(.h2)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.sp2), count: dynamicType.isAccessibilitySize ? 2 : 3), spacing: Spacing.sp2) {
                ForEach(AchievementID.allCases, id: \.self) { achievement in
                    let unlocked = profile.achievements[achievement.rawValue] != nil
                    VStack(spacing: Spacing.sp2) {
                        Image(systemName: achievement.symbol).rankFont(.h1)
                            .foregroundStyle(unlocked ? Palette.gold : Palette.ink3)
                            .accessibilityHidden(true)
                        Text(achievement.title).rankFont(.small).multilineTextAlignment(.center)
                            .foregroundStyle(unlocked ? Palette.ink : Palette.ink2)
                        if achievement == .blitzChampion && !unlocked {
                            Text("Coming in v1.1").rankFont(.micro).foregroundStyle(Palette.ink2)
                        }
                    }.padding(Spacing.sp2).frame(maxWidth: .infinity, minHeight: 100)
                        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md))
                        .accessibilityElement(children: .combine)
                        .accessibilityValue(Text(unlocked ? "Unlocked" : "Locked"))
                }
            }
        }
    }
}
struct AchievementNotification: View {
    let store: AppStore
    var body: some View {
        if let achievement = store.achievementQueue.first {
            HStack(spacing: Spacing.sp3) {
                Image(systemName: achievement.symbol).rankFont(.h2).foregroundStyle(Palette.gold)
                VStack(alignment: .leading) {
                    Text("Achievement unlocked").rankFont(.small)
                    Text(achievement.title).rankFont(.h3)
                }
                Spacer()
            }.padding(Spacing.sp3)
                .foregroundStyle(Palette.surface)
                .background(Palette.ink, in: RoundedRectangle(cornerRadius: Radius.md))
                .padding(Spacing.sp4)
                .allowsHitTesting(false)
                .task(id: achievement) {
                    do { try await Task.sleep(for: .seconds(3)) } catch { return }
                    store.dismissAchievement(achievement)
                }
        }
    }
}
