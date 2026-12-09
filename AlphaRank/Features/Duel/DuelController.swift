import Foundation
import Observation

struct DisplayedDuel: Equatable, Sendable {
    let ask: Ask
    let top: ID
    let bottom: ID
}
enum DuelSelection: Equatable {
    case winner(ID)
    case tie
}
@MainActor @Observable
final class DuelController {
    private let store: AppStore
    let id: ID
    private(set) var pair: DisplayedDuel?
    private(set) var ready=false
    private(set) var busy=false
    private(set) var selection: DuelSelection?
    private(set) var finished=false
    private(set) var invalid=false
    private(set) var alphaWinner: ID?
    private(set) var completedCount=0
    private(set) var totalCount=0
    private(set) var insertedIDs:[ID]=[]
    private(set) var rematchOrigin: Int?
    private var shownAt=ContinuousClock.now
    @ObservationIgnored private var readiness: Task<Void,Never>?
    init(store:AppStore,id:ID) { self.store=store; self.id=id }

    func refresh() {
        readiness?.cancel()
        selection=nil
        ready=false
        if let list=store.list(id) {
            completedCount=list.currentPhaseDuels.count; totalCount=store.estimatedPhaseDuels(list)
            if list.phase == .insert {
                insertedIDs=list.pending
                rematchOrigin = list.pending.first.flatMap { list.order.firstIndex(of: $0) }.map { $0 + 1 }
            }
        }
        guard case .ask(let ask)?=store.currentPlan(id) else {
            pair=nil
            finished=store.list(id)?.status == .done
            invalid = !finished
            return
        }
        invalid = false
        let oriented=store.displayedPair(id,ask:ask)
        pair=DisplayedDuel(ask:ask,top:oriented.top,bottom:oriented.bottom)
        shownAt = .now
        readiness=Task { [weak self] in
            do { try await Task.sleep(for:.milliseconds(300)) } catch { return }
            self?.ready=true
        }
    }
    func choose(_ winner:ID?, reducedMotion:Bool) async {
        guard ready,!busy,let pair else { return }
        busy=true
        ready=false
        selection=winner.map(DuelSelection.winner) ?? .tie
        let elapsed=shownAt.duration(to:.now).components
        let ms=max(0,Int(elapsed.seconds)*1000+Int(elapsed.attoseconds/1_000_000_000_000_000))
        guard let next=await store.answer(id,top:pair.top,bottom:pair.bottom,winner:winner,decisionMs:ms) else {
            selection=nil; ready=true; busy=false
            return
        }
        store.feedback.choice(settings: store.data.settings, final: pair.ask.decidesAlpha)
        completedCount += 1
        if case .done = next { totalCount=completedCount }
        // Data is already durable. Celebrate a newly decided Alpha, never a replayed pair.
        if pair.ask.decidesAlpha, let winner {
            alphaWinner = winner
            try? await Task.sleep(for: .milliseconds(reducedMotion ? 400 : 1200))
            alphaWinner = nil
        } else {
            try? await Task.sleep(for:.milliseconds(reducedMotion ? 150 : 450))
        }
        busy=false
        switch next {
        case .ask: store.feedback.transition(settings: store.data.settings, reducedMotion: reducedMotion); refresh()
        case .done: selection=nil; finished=true
        }
    }
    func undo() async {
        guard !busy else { return }
        busy=true
        ready=false
        let changed=await store.undo(id)
        busy=false
        if changed { store.feedback.undo(settings: store.data.settings); refresh() } else { ready=true }
    }
}
