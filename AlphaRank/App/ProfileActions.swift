import Foundation

extension AppStore {
    func accrueDuel(_ profile: inout Profile, at date: Date = .now, decisionMs: Int, tied: Bool) {
        profile.totals.duels += 1
        profile.totals.timeMs += max(0, decisionMs)
        if tied { profile.totals.ties += 1 }
        profile.xp += experience(for: .duel)
        profile.streak = streakAfterDuel(profile.streak, at: date, calendar: .current)
    }
    func accrueCompletion(_ profile: inout Profile, challenge: Bool) {
        profile.totals.listsDone += 1
        profile.xp += experience(for: .completed)
        if challenge { profile.xp += experience(for: .challengeCompleted) }
    }
    /// Existing Phase 2/3 data already has lifetime totals, but no XP.
    func backfillProfile(_ candidate: inout AppData) {
        if candidate.profile.xp == 0 && candidate.profile.totals.duels > 0 {
            candidate.profile.xp = candidate.profile.totals.duels * experience(for: .duel)
                + candidate.profile.totals.listsDone * experience(for: .completed)
        }
        if candidate.profile.streak.lastDay == nil {
            for duel in candidate.lists.flatMap(\.duels).sorted(by: { $0.createdAt < $1.createdAt }) {
                candidate.profile.streak = streakAfterDuel(candidate.profile.streak,
                    at: Date(timeIntervalSince1970: Double(duel.createdAt) / 1000), calendar: .current)
            }
        }
    }
    var favoriteCategory: CategoryId? {
        let completed = data.lists.filter { $0.status == .done || ($0.status == .archived && $0.completedAt != nil) }
        guard !completed.isEmpty else { return nil }
        return CategoryId.allCases.max { a,b in
            completed.filter { $0.category == a }.count < completed.filter { $0.category == b }.count
        }
    }
}
