import Foundation

extension AppStore {
    func unlockAchievements(_ candidate: inout AppData, event: AchievementEvent = .none, at time: Int64? = nil) -> [AchievementID] {
        let earned = evaluateAchievements(profile: candidate.profile, lists: candidate.lists, event: event)
        for achievement in earned { candidate.profile.achievements[achievement.rawValue] = time ?? timestamp() }
        return earned
    }
    func presentAchievements(_ earned: [AchievementID]) {
        guard !earned.isEmpty else { return }
        achievementQueue.append(contentsOf: earned)
        feedback.achievement(settings: data.settings)
    }
    func dismissAchievement(_ id: AchievementID) {
        if achievementQueue.first == id { achievementQueue.removeFirst() }
    }
}
