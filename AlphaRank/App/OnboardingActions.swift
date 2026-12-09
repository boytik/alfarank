import Foundation

extension AppStore {
    var recommendedTemplate: RankTemplate {
        data.profile.preferredCategories.first.flatMap { category in
            rankTemplates.first { $0.category == category }
        } ?? rankTemplates[0]
    }
    func advanceOnboarding(step: Int, categories: [CategoryId]? = nil, name: String? = nil) async -> Bool {
        var candidate = data
        candidate.onboarding.step = min(4, max(0, step))
        if let categories { candidate.profile.preferredCategories = categories }
        if let name { candidate.profile.name = name.isEmpty ? nil : String(name.prefix(24)) }
        return await commit(candidate)
    }
    func completeOnboarding(template: RankTemplate? = nil) async -> Bool {
        var candidate = data
        candidate.onboarding = OnboardingState(step: 5, done: true)
        if let template { candidate.lists.append(makeTemplateDraft(template)) }
        return await commit(candidate)
    }
    func repeatOnboarding() async -> Bool {
        var candidate = data
        candidate.onboarding = OnboardingState()
        return await commit(candidate)
    }
    func makeTemplateDraft(_ template: RankTemplate) -> RankList {
        var list = RankList(title: template.title, emoji: template.emoji, category: template.category, accent: data.settings.accent, source: .template)
        list.items = template.items.enumerated().map { index, item in Item(name: item.name, emoji: item.emoji, seed: index + 1) }
        return list
    }
}

extension AppStore {
    func createTemplateDraft(_ template: RankTemplate) async -> ID? {
        var candidate = data
        let draft = makeTemplateDraft(template)
        candidate.lists.append(draft)
        return await commit(candidate) ? draft.id : nil
    }
}
