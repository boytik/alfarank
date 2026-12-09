import SwiftUI

struct OnboardingView: View {
    let store: AppStore
    let onFinish: (Route?) -> Void
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @State private var busy = false
    @State private var demoHighlight = false
    @State private var winner = 0
    @State private var round = 0
    @State private var categories: [CategoryId] = []
    @State private var name = ""
    @FocusState private var nameFocused: Bool
    private let foods = ["Pizza", "Sushi", "Burger", "Tacos"]
    private let emojis = ["🍕", "🍣", "🍔", "🎉"]
    private var step: Int { min(store.data.onboarding.step, 4) }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.sp5) {
                RecoveryBanner(store: store)
                HStack {
                    RankProgress(completed: step + 1, total: 5)
                    Button("Skip") { finish(nil) }
                        .frame(minWidth: 44, minHeight: 44)
                        .accessibilityIdentifier("onboardingSkip")
                }
                switch step {
                case 0: welcome
                case 1: trial
                case 2: explanation
                case 3: interests
                default: recommendation
                }
            }
            .padding(Spacing.sp4).frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .background(ArenaBackground())
        .foregroundStyle(Palette.ink)
        .disabled(busy)
        .task {
            categories = store.data.profile.preferredCategories
            name = store.name
        }
    }
    private var welcome: some View {
        VStack(spacing: Spacing.sp4) {
            Image(systemName: "trophy.fill").rankFont(.display).foregroundStyle(Palette.gold)
                .accessibilityHidden(true)
            Text("Alpha Rank").rankFont(.display).textCase(.uppercase)
            Text("Rank anything. Two at a time, down to your number one.")
                .rankFont(.h2).multilineTextAlignment(.center)
            HStack {
                demoCard(0, selected: demoHighlight)
                Image(systemName: "bolt.fill").foregroundStyle(Palette.gold).accessibilityHidden(true)
                demoCard(1, selected: !demoHighlight)
            }.accessibilityHidden(true)
            Button("Try a duel") { advance(1) }.buttonStyle(RankButtonStyle()).accessibilityIdentifier("tryDuel")
            Button("I have a list") { finish(.newList) }.buttonStyle(RankButtonStyle(kind: .secondary))
        }
        .task {
            guard !reducedMotion else { return }
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(3)) } catch { return }
                withAnimation(Motion.easeOut(Motion.base)) { demoHighlight.toggle() }
            }
        }
    }
    private func demoCard(_ index: Int, selected: Bool) -> some View {
        Text(verbatim: emojis[index]).font(.system(size: Spacing.sp8))
            .frame(maxWidth: .infinity, minHeight: 112)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md))
            .overlay(RoundedRectangle(cornerRadius: Radius.md).strokeBorder(selected ? Palette.red : Palette.line, lineWidth: 2))
    }
    private var trial: some View {
        VStack(spacing: Spacing.sp4) {
            if round < 3 {
                Text("Pick your favorite").rankFont(.h1)
                RankProgress(completed: round, total: 3)
                trialButton(winner)
                Text(verbatim: "VS").rankFont(.h3)
                trialButton(round + 1)
            } else {
                HStack(spacing: Spacing.sp4) {
                    if !reducedMotion { Image(systemName: "party.popper.fill").rankFont(.h1).foregroundStyle(Palette.blue) }
                    Image(systemName: "crown.fill").rankFont(.display).foregroundStyle(Palette.gold)
                    if !reducedMotion { Image(systemName: "sparkles").rankFont(.h1).foregroundStyle(Palette.red) }
                }.accessibilityHidden(true)
                Text("Your Alpha").rankFont(.h1)
                demoCard(winner, selected: true)
                Text(LocalizedStringKey(foods[winner])).rankFont(.display)
                Text("That's the whole idea.").rankFont(.body)
                Button("Make my list") { advance(2) }.buttonStyle(RankButtonStyle()).accessibilityIdentifier("makeMyList")
            }
        }
    }
    private func trialButton(_ index: Int) -> some View {
        Button {
            winner = index
            if reducedMotion { round += 1 }
            else { withAnimation(Motion.easeOut(Motion.base)) { round += 1 } }
        } label: {
            VStack {
                Text(verbatim: emojis[index]).font(.system(size: Spacing.sp8)).accessibilityHidden(true)
                Text(LocalizedStringKey(foods[index])).rankFont(.h2)
            }.frame(maxWidth: .infinity, minHeight: 132)
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md))
        }.buttonStyle(.plain).accessibilityIdentifier("trial-\(index)")
    }
    private var explanation: some View {
        VStack(spacing: Spacing.sp4) {
            Text("How it works").rankFont(.h1)
            explain("plus.rectangle.on.rectangle", "Add anything", "Type it, paste it, or pick a ready-made list.")
            explain("bolt.fill", "Duel two at a time", "No dragging fifteen things around. Just tap what you like more.")
            explain("crown.fill", "Meet your Alpha", "A full ranking with tiers, stats and a card to share.")
            Button("Continue") { advance(3) }.buttonStyle(RankButtonStyle()).accessibilityIdentifier("onboardingContinue")
        }
    }
    private func explain(_ icon: String, _ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        RankCard {
            HStack(alignment: .top, spacing: Spacing.sp3) {
                Image(systemName: icon).rankFont(.h2).foregroundStyle(Palette.redText).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Spacing.sp2) {
                    Text(title).rankFont(.h3)
                    Text(detail).rankFont(.body).foregroundStyle(Palette.ink2)
                }
            }
        }
    }
    private var interests: some View {
        VStack(alignment: .leading, spacing: Spacing.sp4) {
            Text("What are you into?").rankFont(.h1)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: Spacing.sp2)], spacing: Spacing.sp2) {
                ForEach(CategoryId.allCases, id: \.self) { category in
                    Button {
                        if categories.contains(category) { categories.removeAll { $0 == category } }
                        else { categories.append(category) }
                    } label: {
                        HStack {
                            Text(verbatim: category.emoji).accessibilityHidden(true)
                            Text(category.title).rankFont(.body)
                            if categories.contains(category) { Image(systemName: "checkmark").accessibilityHidden(true) }
                        }.frame(maxWidth: .infinity, minHeight: 44)
                            .padding(Spacing.sp2)
                            .background(categories.contains(category) ? Palette.surface2 : Palette.surface, in: RoundedRectangle(cornerRadius: Radius.sm))
                    }.buttonStyle(.plain)
                        .accessibilityAddTraits(categories.contains(category) ? .isSelected : [])
                }
            }
            Text("What should we call you? (optional)").rankFont(.h3)
            TextField("Name", text: $name).textFieldStyle(.roundedBorder).focused($nameFocused)
                .frame(minHeight: 44).onChange(of: name) { _, value in name = String(value.prefix(24)) }
            Button("Continue") {
                nameFocused = false
                advance(4, categories: categories, name: name)
            }.buttonStyle(RankButtonStyle()).accessibilityIdentifier("onboardingContinue")
        }
    }
    private var recommendation: some View {
        let template = store.recommendedTemplate
        return VStack(spacing: Spacing.sp4) {
            Text("Your first list").rankFont(.h1)
            RankCard {
                VStack(alignment: .leading, spacing: Spacing.sp2) {
                    Text(verbatim: template.emoji).rankFont(.display).accessibilityHidden(true)
                    Text(verbatim: template.title).rankFont(.h2)
                    Text(verbatim: RankCopy.estimate(items: template.items.count, duels: template.estimatedDuels, locale: locale)).rankFont(.body)
                }
            }
            Button("Rank this list") { finish(nil, template: template) }.buttonStyle(RankButtonStyle()).accessibilityIdentifier("rankRecommended")
            Button("Choose another") { finish(.templates) }.buttonStyle(RankButtonStyle(kind: .secondary))
            Button("Start from scratch") { finish(.newList) }.buttonStyle(RankButtonStyle(kind: .ghost))
        }
    }
    private func advance(_ step: Int, categories: [CategoryId]? = nil, name: String? = nil) {
        busy = true
        Task {
            _ = await store.advanceOnboarding(step: step, categories: categories, name: name)
            busy = false
        }
    }
    private func finish(_ route: Route?, template: RankTemplate? = nil) {
        busy = true
        Task {
            if await store.completeOnboarding(template: template) {
                onFinish(template == nil ? route : store.data.lists.last.map { .start($0.id) })
            }
            busy = false
        }
    }
}
