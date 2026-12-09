import SwiftUI

enum CoachTip: String, CaseIterable, Sendable {
    case duelTie = "duel.tie"
    case duelUndo = "duel.undo"
    case duelFinal = "duel.final"
    case rankingDrag = "ranking.drag"
    case rankingTiers = "ranking.tiers"
    case homeCreate = "home.create"
    case rankingShare = "ranking.share"

    var message: LocalizedStringKey {
        switch self {
        case .duelTie: "Can't choose? Call it a tie — it happens."
        case .duelUndo: "Tapped the wrong one? Undo any pick."
        case .duelFinal: "This one decides your Alpha."
        case .rankingDrag: "Disagree? Drag to nudge the order."
        case .rankingTiers: "Drag the line to move items between tiers."
        case .homeCreate: "Start a new list here."
        case .rankingShare: "Turn your ranking into a card."
        }
    }
    var bottom: Bool { self == .duelTie || self == .rankingShare }
}

extension AppStore {
    func hasSeenTip(_ tip: CoachTip) -> Bool { data.profile.coachMarks.contains(tip.rawValue) }
    func markTipSeen(_ tip: CoachTip) {
        guard !mutationBusy, !hasSeenTip(tip) else { return }
        var candidate = data
        candidate.profile.coachMarks.append(tip.rawValue)
        stage(candidate)
    }
    func resetTips() async -> Bool {
        var candidate = data
        candidate.profile.coachMarks = []
        return await commit(candidate)
    }
}

private struct CoachMarkModifier: ViewModifier {
    let store: AppStore
    let tips: [CoachTip]
    @State private var active: CoachTip?
    var next: CoachTip? { tips.first { !store.hasSeenTip($0) } }
    var taskID: String? { active == nil ? next?.rawValue : nil }
    func body(content: Content) -> some View {
        content
            .overlay(alignment: active?.bottom == true ? .bottomTrailing : .topTrailing) {
                if let active {
                    VStack(alignment: .trailing, spacing: 0) {
                        if !active.bottom { pointer(rotation: 0) }
                        Text(active.message).rankFont(.small)
                            .padding(Spacing.sp3)
                            .foregroundStyle(Palette.surface)
                            .background(Palette.ink, in: RoundedRectangle(cornerRadius: Radius.md))
                        if active.bottom { pointer(rotation: 180) }
                    }.frame(maxWidth: 260, alignment: .trailing)
                        .padding(.horizontal, Spacing.sp4)
                        .padding(active.bottom ? .bottom : .top, active.bottom ? 76 : Spacing.sp2)
                        .allowsHitTesting(false)
                        .accessibilityIdentifier("coachTip-" + active.rawValue)
                }
            }
            .simultaneousGesture(TapGesture().onEnded { active = nil })
            .task(id: taskID) {
                guard let tip = next, active == nil else { return }
                do { try await Task.sleep(for: .milliseconds(350)) } catch { return }
                guard tips.contains(tip), !store.hasSeenTip(tip), !store.mutationBusy else { return }
                active = tip
                store.markTipSeen(tip)
            }
            .onDisappear { active = nil }
    }
    private func pointer(rotation: Double) -> some View {
        Image(systemName: "triangle.fill")
            .font(.system(size: 12)).rotationEffect(.degrees(rotation))
            .foregroundStyle(Palette.ink).padding(.trailing, Spacing.sp4)
            .accessibilityHidden(true)
    }
}

extension View {
    /// Call with currently rendered controls only; future ranking controls
    /// use the same persisted tips when their features become available.
    func coachMarks(_ store: AppStore, tips: [CoachTip]) -> some View {
        modifier(CoachMarkModifier(store: store, tips: tips))
    }
}
