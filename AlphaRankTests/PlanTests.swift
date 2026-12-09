import XCTest
@testable import AlphaRank

private struct Seeded: RandomNumberGenerator {
    var state: UInt64 = 0xA17A_2026
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
private typealias Oracle = (ID, ID) -> ID?
private struct PlayResult {
    var asks: [Ask]
    var snapshot: Snapshot
    var done: Done
}
private func ids(_ n: Int) -> [ID] { (0..<n).map { "i\($0)" } }
private func oracle(_ truth: [ID]) -> Oracle {
    let places = Dictionary(uniqueKeysWithValues: truth.enumerated().map { ($1, $0) })
    return { a, b in (places[a] ?? Int.max) < (places[b] ?? Int.max) ? a : b }
}
private func answer(_ ask: Ask, _ oracle: Oracle, index: Int = 0) -> Duel {
    Duel(id: "d\(index)", aId: ask.aId, bId: ask.bId, winnerId: oracle(ask.aId, ask.bId),
         decisionMs: 500, mode: .classic, kind: ask.kind, round: ask.round, createdAt: Int64(index))
}
private func play(_ start: Snapshot, _ oracle: Oracle) -> PlayResult {
    var snap = start
    var asks: [Ask] = []
    for _ in 0..<100_000 {
        switch plan(snap) {
        case .done(let done): return PlayResult(asks: asks, snapshot: snap, done: done)
        case .ask(let ask):
            asks.append(ask)
            snap.duels.append(answer(ask, oracle, index: snap.duels.count))
        }
    }
    XCTFail("plan did not terminate")
    return PlayResult(asks: asks, snapshot: snap, done: Done(order: []))
}
private func conflicts(_ order: [ID], _ log: [Duel]) -> [Duel] {
    let places = Dictionary(uniqueKeysWithValues: order.enumerated().map { ($1, $0) })
    var latest: [String: Duel] = [:]
    for duel in log { latest[pairKey(duel.aId, duel.bId)] = duel }
    return latest.values.filter {
        guard let winner = $0.winnerId,
              let a = places[winner], let b = places[winner == $0.aId ? $0.bId : $0.aId] else { return false }
        return a > b
    }
}
final class PlanTests: XCTestCase {
    func testFullRankingProperties() {
        var rng = Seeded()
        for n in 2...64 {
            for _ in 0..<150 {
                let truth = ids(n).shuffled(using: &rng)
                let result = play(Snapshot(seedOrder: truth.shuffled(using: &rng)), oracle(truth))
                let asks = result.asks
                let finals = asks.filter(\.decidesAlpha)
                let rounds = asks.map(\.round)
                guard let final = finals.first else { return XCTFail("No final at n=\(n)") }
                if result.done.order != truth || !(minDuels(n)...maxDuels(n)).contains(asks.count)
                    || finals.count != 1 || final != asks.first(where: { $0.round == $0.totalRounds })
                    || oracle(truth)(final.aId, final.bId) != truth.first
                    || final.kind != .rank || final.allowTie || final.totalRounds != totalRounds(n)
                    || rounds != rounds.sorted() || !rounds.allSatisfy({ (1...totalRounds(n)).contains($0) })
                    || asks.filter({ !$0.allowTie }).count != 1
                    || Set(asks.map({ pairKey($0.aId, $0.bId) })).count != asks.count
                    || !conflicts(result.done.order, result.snapshot.duels).isEmpty {
                    return XCTFail("Ranking guarantees violated n=\(n), truth=\(truth), asks=\(asks)")
                }
            }
        }
    }
    func testExactBoundsForEveryEightItemPermutation() {
        // Fix the seed and exhaust all 8! truth permutations. Relabelling IDs
        // maps every possible seed/truth combination to one of these same 8!
        // relative orders, so this covers every ordering structurally.
        let seed = ids(8)
        var low = Int.max, high = 0, count = 0
        func visit(_ truth: [ID], _ rest: [ID]) {
            if rest.isEmpty {
                let result = play(Snapshot(seedOrder: seed), oracle(truth))
                low = min(low, result.asks.count); high = max(high, result.asks.count)
                count += 1
                return
            }
            for i in rest.indices {
                var tail = rest
                let next = tail.remove(at: i)
                visit(truth + [next], tail)
            }
        }
        visit([], seed)
        XCTAssertEqual(count, 40_320)
        XCTAssertEqual(low, minDuels(8))
        XCTAssertEqual(high, maxDuels(8))
    }
    func testBestFirstSeedAndEmptySingleton() {
        XCTAssertEqual(plan(Snapshot()), .done(Done(order: [])))
        XCTAssertEqual(plan(Snapshot(seedOrder: ["a"])), .done(Done(order: ["a"])))
        XCTAssertEqual(maxDuels(0), 0)
        for n in 2...64 {
            let truth = ids(n)
            XCTAssertEqual(play(Snapshot(seedOrder: truth), oracle(truth)).asks.count, minDuels(n))
        }
    }
    func testUndoResumeAndLatestAnswer() {
        var snap = Snapshot(seedOrder: ids(16))
        let choose = oracle(ids(16).reversed())
        while case let .ask(ask) = plan(snap) {
            let old = snap
            let d = answer(ask, choose)
            snap.duels.append(d)
            var renumbered = old
            var changed = d
            changed.id = "changed"; changed.createdAt = 999; changed.decisionMs = 777
            renumbered.duels.append(changed)
            XCTAssertEqual(plan(snap), plan(renumbered))
            snap.duels.removeLast()
            XCTAssertEqual(plan(snap), .ask(ask))
            snap.duels.append(d)
        }
        let d1 = Duel(aId: "a", bId: "b", winnerId: "a", decisionMs: 0, mode: .classic, kind: .rank, round: 1)
        var d2 = d1; d2.winnerId = "b"
        XCTAssertEqual(plan(Snapshot(seedOrder: ["a", "b"], duels: [d1,d2])), .done(Done(order: ["b","a"])))
    }
    func testTiesAreStable() {
        var rng = Seeded()
        let seed = ids(12).shuffled(using: &rng)
        func group(_ id: ID) -> Int { (Int(id.dropFirst()) ?? 0) / 3 }
        let result = play(Snapshot(seedOrder: seed)) { a,b in group(a) == group(b) ? nil : group(a) < group(b) ? a : b }
        let groups = result.done.order.map(group)
        XCTAssertEqual(groups, groups.sorted())
        XCTAssertEqual(result.done.order, seed.sorted { group($0) < group($1) })
        XCTAssertTrue(conflicts(result.done.order, result.snapshot.duels).isEmpty)
    }
    func testIntransitiveAnswers() {
        var rng = Seeded()
        for _ in 0..<500 {
            let n = Int.random(in: 4...47, using: &rng)
            let all = ids(n)
            let result = play(Snapshot(seedOrder: all.shuffled(using: &rng))) { a,b in
                ((Int(a.dropFirst()) ?? 0) - (Int(b.dropFirst()) ?? 0) + 300) % 3 == 1 ? a : b
            }
            XCTAssertEqual(Set(result.done.order), Set(all))
            XCTAssertEqual(result.done.order.count, n)
            XCTAssertLessThanOrEqual(result.asks.count, maxDuels(n))
            XCTAssertTrue(conflicts(result.done.order, result.snapshot.duels).isEmpty)
        }
    }
    func testInsertionOneAndMany() {
        var rng = Seeded()
        let truth = ids(16).shuffled(using: &rng)
        let original = play(Snapshot(seedOrder: truth.shuffled(using: &rng)), oracle(truth))
        var order = original.done.order, log = original.snapshot.duels, all = truth
        for k in 1...5 {
            let newcomer = "x\(k)"
            all.insert(newcomer, at: k * 3)
            let result = play(Snapshot(phase: .insert, seedOrder: all, order: order, pending: [newcomer], duels: log), oracle(all))
            XCTAssertEqual(result.done.order, all)
            XCTAssertLessThanOrEqual(result.asks.count, totalRounds(order.count + 1))
            XCTAssertTrue(result.asks.allSatisfy { $0.kind == .insert && !$0.decidesAlpha && $0.allowTie })
            XCTAssertTrue(conflicts(result.done.order, result.snapshot.duels).isEmpty)
            order = result.done.order; log = result.snapshot.duels
        }
        let five = ["a","b","c","d","e"]
        var combined = truth
        for (i, x) in five.enumerated() { combined.insert(x, at: i * 4 + 3) }
        let result = play(Snapshot(phase: .insert, order: truth, pending: five, duels: original.snapshot.duels), oracle(combined))
        XCTAssertEqual(result.done.order, combined)
        XCTAssertLessThanOrEqual(result.asks.count, five.count * totalRounds(21))
        // An existing strict comparison narrows the window; a known tie is replayed.
        XCTAssertEqual(plan(Snapshot(phase: .insert, order: ["a"], pending: ["x"], duels: [
            Duel(aId: "x", bId: "a", winnerId: nil, decisionMs: 1, mode: .classic, kind: .insert, round: 0)
        ])), .done(Done(order: ["a","x"])))
    }
    private func rematch(_ original: PlayResult, from p2: Int, to p1: Int) -> (Snapshot, Oracle) {
        let order = original.done.order, w = order[p2], l = order[p1]
        let log = original.snapshot.duels.filter { $0.aId != w && $0.bId != w }
        let duel = Duel(aId: w, bId: l, winnerId: w, decisionMs: 3000, mode: .rematch, kind: .insert, round: 0)
        let choose = oracle(order)
        return (Snapshot(phase: .insert, order: order.filter { $0 != w }, pending: [w], above: l, duels: log + [duel]),
                { a,b in pairKey(a,b) == pairKey(w,l) ? w : choose(a,b) })
    }
    func testRematch() {
        var rng = Seeded()
        for _ in 0..<500 {
            let n = Int.random(in: 4...32, using: &rng)
            let truth = ids(n).shuffled(using: &rng)
            let original = play(Snapshot(seedOrder: truth.shuffled(using: &rng)), oracle(truth))
            let p1 = Int.random(in: 0..<n-1, using: &rng), p2 = Int.random(in: p1+1..<n, using: &rng)
            let (snap, choose) = rematch(original, from: p2, to: p1)
            let result = play(snap, choose)
            let w = truth[p2], l = truth[p1]
            XCTAssertEqual(Set(result.done.order), Set(truth))
            XCTAssertLessThan(result.done.order.firstIndex(of: w) ?? n, result.done.order.firstIndex(of: l) ?? 0)
            XCTAssertTrue(conflicts(result.done.order, result.snapshot.duels).isEmpty)
            XCTAssertTrue(result.asks.allSatisfy { $0.kind == .insert && $0.allowTie && ($0.aId == w || $0.bId == w) })
            XCTAssertLessThanOrEqual(result.asks.count, totalRounds(p1+2))
            XCTAssertEqual(plan(Snapshot(phase: .insert, order: truth)), .done(Done(order: truth)))
        }
    }
    func testResumeRematch() {
        let truth = ids(16)
        let original = play(Snapshot(seedOrder: truth), oracle(truth))
        let (start, choose) = rematch(original, from: 12, to: 2)
        let full = play(start, choose)
        var snap = start
        XCTAssertFalse(full.asks.isEmpty)
        for ask in full.asks {
            XCTAssertEqual(plan(snap), .ask(ask))
            snap.duels.append(answer(ask, choose))
        }
        XCTAssertEqual(plan(snap), .done(full.done))
    }
    func testBracketAndPodium() {
        var rng = Seeded()
        for n in 2...64 {
            let truth = ids(n).shuffled(using: &rng)
            let seed = truth.shuffled(using: &rng)
            let winner = play(Snapshot(goal: .top1, seedOrder: seed), oracle(truth))
            XCTAssertEqual(winner.asks.count, n-1)
            XCTAssertEqual(winner.done.order, Array(truth.prefix(1)))
            XCTAssertEqual(winner.done.champion, truth.first)
            XCTAssertEqual(winner.asks.filter(\.decidesAlpha), Array(winner.asks.suffix(1)))
            XCTAssertTrue(winner.asks.allSatisfy { $0.kind == .bracket && !$0.allowTie && (1...totalRounds(n)).contains($0.round) })
            let podium = play(Snapshot(goal: .podium, seedOrder: seed), oracle(truth))
            XCTAssertEqual(podium.done.podium, Array(truth.prefix(3)))
            XCTAssertLessThanOrEqual(podium.asks.count, podiumMaxDuels(n))
            XCTAssertGreaterThanOrEqual(podium.asks.count, n-1)
        }
    }
    func testPodiumUpperBoundCounterexample() {
        let seed = [2,24,8,20,12,14,34,22,0,5,25,35,10,13,9,28,16,26,15,21,6,3,18,30,32,1,7,23,31,29,19,11,4,33,17,27].map { "i\($0)" }
        let result = play(Snapshot(goal: .podium, seedOrder: seed), oracle(ids(36)))
        XCTAssertEqual(result.asks.count, 49)
        XCTAssertEqual(result.done.order, Array(ids(36).prefix(3)))
        XCTAssertEqual(podiumMaxDuels(36), 49)
        XCTAssertEqual(podiumMaxDuels(16), 23)
        XCTAssertEqual(podiumMaxDuels(2), 1)
        XCTAssertEqual(podiumMaxDuels(0), 0)
    }
    func testBracketInsertion() {
        let truth = ids(8)
        var newTruth = truth; newTruth.insert("x", at: 1)
        for goal in [Goal.podium, .top1] {
            let original = play(Snapshot(goal: goal, seedOrder: truth), oracle(truth))
            let result = play(Snapshot(goal: goal, phase: .insert, order: original.done.order, pending: ["x"], duels: original.snapshot.duels), oracle(newTruth))
            XCTAssertEqual(result.done.order, Array(newTruth.prefix(goal == .top1 ? 1 : 3)))
            XCTAssertEqual(result.asks.count, goal == .top1 ? 1 : 2)
        }
    }
    func testSharedRankingReusesAgreement() {
        var rng = Seeded()
        var saved = 0
        for _ in 0..<200 {
            let n = Int.random(in: 8...31, using: &rng)
            let all = ids(n), t1 = all.shuffled(using: &rng)
            var t2 = t1
            for _ in 0..<3 {
                let i = Int.random(in: 0..<n-1, using: &rng)
                t2.swapAt(i, i+1)
            }
            let p1 = play(Snapshot(seedOrder: all.shuffled(using: &rng)), oracle(t1))
            let p2 = play(Snapshot(seedOrder: all.shuffled(using: &rng)), oracle(t2))
            var m2: [String: Duel] = [:]
            for d in p2.snapshot.duels { m2[pairKey(d.aId,d.bId)] = d }
            let agreed = p1.snapshot.duels.filter { d in
                guard let other = m2[pairKey(d.aId,d.bId)] else { return false }
                return d.winnerId == other.winnerId
            }
            let score = Dictionary(uniqueKeysWithValues: all.map { x in (x, (t1.firstIndex(of: x) ?? 0) + (t2.firstIndex(of: x) ?? 0)) })
            let seed = all.sorted { score[$0, default: 0] < score[$1, default: 0] }
            let joint = play(Snapshot(seedOrder: seed, duels: agreed), oracle(t2))
            let fresh = play(Snapshot(seedOrder: seed), oracle(t2))
            XCTAssertEqual(joint.done.order, t2)
            XCTAssertTrue(conflicts(joint.done.order, joint.snapshot.duels).isEmpty)
            saved += fresh.asks.count - joint.asks.count
        }
        XCTAssertGreaterThan(saved, 0)
    }
    func testPerformance64() {
        let truth = ids(64).reversed()
        let completed = play(Snapshot(seedOrder: ids(64)), oracle(Array(truth)))
        var snap = completed.snapshot
        snap.duels.removeLast()
        let start = ContinuousClock.now
        for _ in 0..<100 { _ = plan(snap) }
        let duration = start.duration(to: .now)
        XCTAssertLessThan(duration, .milliseconds(500), "Mean plan time must be under 5 ms")
    }
}
