import SwiftUI

struct ProfileView: View {
    let store: AppStore
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicType
    @FocusState private var nameFocused: Bool
    private var profile: Profile { store.data.profile }
    
    var body: some View {
        @Bindable var store = store
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.sp4) {
                Text("Profile").rankFont(.h1)
                TextField("Name", text: $store.name).textFieldStyle(.roundedBorder)
                    .focused($nameFocused).submitLabel(.done).onSubmit { nameFocused = false }
                    .frame(minHeight: 44).onChange(of: store.name) { _, value in
                        if value.count > 24 { store.name = String(value.prefix(24)) }
                    }
                levelCard
                RankCard {
                    HStack {
                        Image(systemName: "flame.fill").rankFont(.display).foregroundStyle(Palette.redText).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: Spacing.sp1) {
                            Text("Day streak").rankFont(.small).foregroundStyle(Palette.ink2)
                            Text(verbatim: currentStreak(profile.streak, at: .now, calendar: .current).formatted(.number.locale(locale))).rankFont(.h1)
                        }
                        Spacer()
                    }
                }
                Text("Your stats").rankFont(.h2)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.sp3), count: dynamicType.isAccessibilitySize ? 1 : 2), spacing: Spacing.sp3) {
                    metric("Duels", value: profile.totals.duels.formatted(.number.locale(locale)), symbol: "bolt.fill")
                    metric("Lists ranked", value: profile.totals.listsDone.formatted(.number.locale(locale)), symbol: "list.bullet.rectangle")
                    metric("Ties", value: profile.totals.ties.formatted(.number.locale(locale)), symbol: "equal.circle")
                    metric("Time spent", value: String(format: RankCopy.localized("duel.durationMinutes", locale: locale), locale: locale, profile.totals.timeMs / 60000), symbol: "clock")
                }
                if let favorite = store.favoriteCategory {
                    RankCard {
                        VStack(alignment: .leading, spacing: Spacing.sp2) {
                            Text("Favorite category").rankFont(.small).foregroundStyle(Palette.ink2)
                            HStack { Text(verbatim: favorite.emoji).accessibilityHidden(true); Text(favorite.title).rankFont(.h2) }
                        }
                    }
                } else {
                    RankCard { Text("Finish your first ranking to see stats").rankFont(.body).foregroundStyle(Palette.ink2) }
                }
                AchievementsView(profile: profile)
            }.padding(Spacing.sp4).frame(maxWidth: 520).frame(maxWidth: .infinity)
        }.background(ArenaBackground()).navigationTitle("Profile")
    }
    private var levelCard: some View {
        let level = levelProgress(xp: profile.xp)
        return RankCard {
            VStack(spacing: Spacing.sp3) {
                ZStack {
                    Circle().stroke(Palette.line, lineWidth: Spacing.sp2)
                    Circle().trim(from: 0, to: min(1, max(0, level.progress))).stroke(Palette.gold, style: StrokeStyle(lineWidth: Spacing.sp2, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack {
                        Text("Level").rankFont(.small)
                        Text(verbatim: level.level.formatted(.number.locale(locale))).rankFont(.display)
                    }
                }.frame(width: 112, height: 112)
                Text(LocalizedStringKey(levelTitle(level.level))).rankFont(.h1)
                if level.stars > 0 {
                    HStack { Image(systemName: "star.fill").foregroundStyle(Palette.gold); Text(verbatim: level.stars.formatted(.number.locale(locale))).rankFont(.h3) }
                }
                Text(verbatim: String(format: RankCopy.localized("profile.xp", locale: locale), locale: locale, profile.xp, level.nextXP))
                    .rankFont(.small).foregroundStyle(Palette.ink2)
            }.frame(maxWidth: .infinity)
        }.accessibilityElement(children: .combine)
    }
    private func levelTitle(_ level: Int) -> String {
        ["Rookie","Challenger","Contender","Duelist","Quarterfinalist","Semifinalist","Finalist","Champion","Grand Champion","Alpha"][max(0,min(9,level-1))]
    }
    private func metric(_ title: LocalizedStringKey, value: String, symbol: String) -> some View {
        RankCard {
            VStack(alignment: .leading, spacing: Spacing.sp2) {
                Image(systemName: symbol).foregroundStyle(Palette.redText).accessibilityHidden(true)
                Text(title).rankFont(.small).foregroundStyle(Palette.ink2)
                Text(verbatim: value).rankFont(.h2)
            }
        }.accessibilityElement(children: .combine)
    }
}
