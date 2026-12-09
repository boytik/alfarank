import Foundation

enum AchievementID: String, CaseIterable, Codable, Sendable {
    case firstDuel = "first_duel"
    case firstAlpha = "first_alpha"
    case noRegrets = "no_regrets"
    case photoFinish = "photo_finish"
    case runItBack = "run_it_back"
    case underdog
    case trueToSeed = "true_to_seed"
    case bigBracket = "big_bracket"
    case rankingMachine = "ranking_machine"
    case duelist
    case onARoll = "on_a_roll"
    case yourTurn = "your_turn"
    case challengeAccepted = "challenge_accepted"
    case twinTaste = "twin_taste"
    case clash
    case blitzChampion = "blitz_champion"
}
enum AchievementEvent: Equatable, Sendable {
    case none
    case duel
    case completed
    case rematchChanged
    case challengeSent
    case compared(matchPercent: Int)
}
/// Returns only newly earned IDs, in catalog order. The caller persists the
/// award timestamps atomically along with the event.
func evaluateAchievements(profile: Profile, lists: [RankList], event: AchievementEvent = .none) -> [AchievementID] {
    let completed = lists.filter { $0.status == .done || ($0.status == .archived && $0.completedAt != nil) }
    func championSeed(_ list: RankList) -> Int? {
        guard let champion = list.order.first else { return nil }
        return list.items.first { $0.id == champion }?.seed
    }
    func matches(_ id: AchievementID) -> Bool {
        switch id {
        case .firstDuel: return profile.totals.duels >= 1 || event == .duel
        case .firstAlpha: return profile.totals.listsDone >= 1 || !completed.isEmpty || event == .completed
        case .noRegrets:
            return completed.contains { $0.undos == 0 && !$0.duels.contains { !$0.voided && $0.winnerId == nil } }
        case .photoFinish: return profile.totals.ties >= 10
        case .runItBack: return event == .rematchChanged
        case .underdog: return completed.contains { (championSeed($0) ?? 0) >= 5 }
        case .trueToSeed: return completed.contains { championSeed($0) == 1 }
        case .bigBracket: return completed.contains { $0.items.filter { !$0.unranked }.count >= 32 }
        case .rankingMachine: return profile.totals.listsDone >= 10
        case .duelist: return profile.totals.duels >= 500
        case .onARoll: return profile.streak.count >= 7
        case .yourTurn: return event == .challengeSent
        case .challengeAccepted: return completed.contains { $0.source == .challenge }
        case .twinTaste:
            if case .compared(let matchPercent) = event { return matchPercent >= 90 }
            return false
        case .clash: return completed.contains { $0.source == .champions }
        case .blitzChampion: return completed.contains { $0.mode == .blitz && $0.items.filter { !$0.unranked }.count >= 8 }
        }
    }
    return AchievementID.allCases.filter { profile.achievements[$0.rawValue] == nil && matches($0) }
}
enum XPEvent: Sendable { case duel, completed, challengeCompleted, comparison }
func experience(for event: XPEvent) -> Int {
    switch event {
    case .duel: return 10
    case .completed: return 50
    case .challengeCompleted: return 30
    case .comparison: return 20
    }
}
struct LevelProgress: Equatable, Sendable {
    let level: Int
    let stars: Int
    let floorXP: Int
    let nextXP: Int
    let progress: Double
}
func levelThreshold(_ level: Int) -> Int {
    let bounded = min(10, max(1, level))
    return 100 * bounded * (bounded - 1) / 2
}
func levelProgress(xp: Int) -> LevelProgress {
    let xp = max(0, xp)
    let level = (1...10).last { levelThreshold($0) <= xp } ?? 1
    let stars = level == 10 ? max(0, xp / 2000 - 2) : 0
    let floor = level < 10 ? levelThreshold(level) : (stars == 0 ? 4500 : (stars + 2) * 2000)
    let next = level < 10 ? levelThreshold(level+1) : (stars + 3) * 2000
    return LevelProgress(level: level, stars: stars, floorXP: floor, nextXP: next,
                         progress: Double(xp - floor) / Double(next - floor))
}
/// A Gregorian calendar with the supplied timezone makes the persisted day
/// key independent of language/locale while respecting local midnight/DST.
private func dayKey(_ date: Date, calendar: Calendar) -> String {
    let c = calendar.dateComponents([.year,.month,.day], from: date)
    return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
}
func streakAfterDuel(_ old: Streak, at date: Date, calendar: Calendar) -> Streak {
    var local = Calendar(identifier: .gregorian)
    local.timeZone = calendar.timeZone
    let today = dayKey(date, calendar: local)
    if old.lastDay == today { return old }
    let yesterday = local.date(byAdding: .day, value: -1, to: local.startOfDay(for: date)).map { dayKey($0, calendar: local) }
    return Streak(count: yesterday != nil && old.lastDay == yesterday ? max(0, old.count) + 1 : 1, lastDay: today)
}
func currentStreak(_ streak: Streak, at date: Date, calendar: Calendar) -> Int {
    var local = Calendar(identifier: .gregorian)
    local.timeZone = calendar.timeZone
    let today = dayKey(date, calendar: local)
    let yesterday = local.date(byAdding: .day, value: -1, to: local.startOfDay(for: date)).map { dayKey($0, calendar: local) }
    return streak.lastDay == today || (yesterday != nil && streak.lastDay == yesterday) ? streak.count : 0
}
