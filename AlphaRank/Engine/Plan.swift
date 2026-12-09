import Foundation

// A fresh, local tree is replayed for every call. The duel log is the only
// source of previously answered comparisons; no continuation is persisted.
func pairKey(_ a: ID, _ b: ID) -> String {
    a.utf16.lexicographicallyPrecedes(b.utf16) ? "\(a)|\(b)" : "\(b)|\(a)"
}
func totalRounds(_ n: Int) -> Int {
    n < 2 ? 0 : Int.bitWidth - (n - 1).leadingZeroBitCount
}
func maxDuels(_ n: Int) -> Int {
    guard n >= 2 else { return 0 }
    let k = totalRounds(n)
    return n * k - (1 << k) + 1
}
/// Conservative upper bound from the sizes of the three knockout pools.
/// k-1 silver comparisons and at most 2k-3 bronze comparisons after n-1.
func podiumMaxDuels(_ n: Int) -> Int {
    guard n > 2 else { return max(0, n - 1) }
    return n + 3 * totalRounds(n) - 5
}
func minDuels(_ n: Int) -> Int {
    guard n >= 2 else { return 0 }
    return minDuels(n / 2) + minDuels(n - n / 2) + n / 2
}

private enum Answer { case winner(ID), tie }
private struct NeedAnswer: Error { let ask: Ask }
private struct Context {
    var store: [String: Answer]
    var kind: AskKind = .rank
    var round = 0
    var totalRounds = 0
    var decidesAlpha = false
}
func plan(_ snapshot: Snapshot) -> Plan {
    var store: [String: Answer] = [:]
    for duel in snapshot.duels {
        store[pairKey(duel.aId, duel.bId)] = duel.winnerId.map(Answer.winner) ?? .tie
    }
    let context = Context(store: store, totalRounds: snapshot.phase == .rank ? totalRounds(snapshot.seedOrder.count) : 0)
    do { return .done(try run(snapshot, context)) }
    catch { return .ask(error.ask) }
}

private func run(_ snapshot: Snapshot, _ context: Context) throws(NeedAnswer) -> Done {
    if snapshot.phase == .rank { return try rank(snapshot.seedOrder, snapshot.goal, context) }
    var order = snapshot.order
    var above = snapshot.above
    var ctx = context
    ctx.kind = .insert
    for x in snapshot.pending {
        order = try insert(order, x, above, snapshot.goal, ctx)
        above = nil
    }
    return Done(order: order)
}

private func rank(_ ids: [ID], _ goal: Goal, _ ctx: Context) throws(NeedAnswer) -> Done {
    if goal == .full { return Done(order: try mergeSort(ids, ctx)) }
    let ko = try bracket(ids, ctx)
    var podium = [ko.champ].compactMap { $0 }
    if goal == .podium {
        let lost = ko.champ.flatMap { ko.lostTo[$0] } ?? []
        var secondContext = ctx
        secondContext.totalRounds = totalRounds(lost.count)
        let second = try bracket(lost, secondContext)
        if let champ = second.champ { podium.append(champ) }
        let candidates = lost + (second.champ.flatMap { ko.lostTo[$0] } ?? [])
        var seen = Set<ID>()
        let pool = candidates.filter { seen.insert($0).inserted && $0 != second.champ }
        var thirdContext = ctx
        thirdContext.totalRounds = totalRounds(pool.count)
        let third = try bracket(pool, thirdContext)
        if let champ = third.champ { podium.append(champ) }
    }
    return Done(order: podium, champion: ko.champ, podium: podium)
}

private func insert(_ order: [ID], _ x: ID, _ above: ID?, _ goal: Goal, _ ctx: Context) throws(NeedAnswer) -> [ID] {
    if goal != .full {
        let places = goal == .top1 ? 1 : 3
        for p in 0..<min(places, order.count) {
            if try compare(x, order[p], ctx) > 0 {
                return Array((Array(order.prefix(p)) + [x] + Array(order.dropFirst(p))).prefix(places))
            }
        }
        return Array((order + [x]).prefix(places))
    }
    var lo = 0
    var hi = above.flatMap { order.firstIndex(of: $0) } ?? order.count
    let free = hi
    for (p, id) in order.enumerated() {
        guard case .winner(let winner)? = ctx.store[pairKey(x, id)] else { continue }
        if winner == x { hi = min(hi, p) }
        else { lo = max(lo, p + 1) }
    }
    if lo > hi { hi = free }
    while lo < hi {
        let mid = (lo + hi) >> 1
        if try compare(x, order[mid], ctx) > 0 { hi = mid }
        else { lo = mid + 1 }
    }
    return Array(order.prefix(lo)) + [x] + Array(order.dropFirst(lo))
}

private final class Node {
    let depth: Int
    let left: Node?
    let right: Node?
    var sorted: [ID]
    var winner: ID?
    init(_ ids: ArraySlice<ID>, depth: Int) {
        self.depth = depth
        if ids.count <= 1 {
            sorted = Array(ids)
            winner = ids.first
            left = nil
            right = nil
        } else {
            let mid = ids.startIndex + (ids.count >> 1)
            left = Node(ids[..<mid], depth: depth + 1)
            right = Node(ids[mid...], depth: depth + 1)
            sorted = []
        }
    }
}
private func levelsOf(_ root: Node) -> [[Node]] {
    var levels: [[Node]] = []
    func collect(_ node: Node) {
        guard let left = node.left, let right = node.right else { return }
        while levels.count <= node.depth { levels.append([]) }
        levels[node.depth].append(node)
        collect(left)
        collect(right)
    }
    collect(root)
    return levels
}
private func mergeSort(_ ids: [ID], _ ctx: Context) throws(NeedAnswer) -> [ID] {
    guard ids.count > 1 else { return ids }
    let root = Node(ids[...], depth: 0)
    let levels = levelsOf(root)
    for d in levels.indices.reversed() {
        for node in levels[d] {
            guard let left = node.left, let right = node.right else { continue }
            var local = ctx
            local.round = ctx.totalRounds - d
            node.sorted = try merge(left.sorted, right.sorted, local, isRoot: d == 0)
        }
    }
    return root.sorted
}
private func merge(_ left: [ID], _ right: [ID], _ ctx: Context, isRoot: Bool) throws(NeedAnswer) -> [ID] {
    var out: [ID] = []
    var i = 0
    var j = 0
    while i < left.count && j < right.count {
        var local = ctx
        local.decidesAlpha = isRoot && i == 0 && j == 0
        if try compare(left[i], right[j], local) >= 0 {
            out.append(left[i]); i += 1
        } else {
            out.append(right[j]); j += 1
        }
    }
    out.append(contentsOf: left.dropFirst(i))
    out.append(contentsOf: right.dropFirst(j))
    return out
}
private struct BracketResult {
    let champ: ID?
    let lostTo: [ID: [ID]]
}
private func bracket(_ ids: [ID], _ ctx: Context) throws(NeedAnswer) -> BracketResult {
    var lostTo: [ID: [ID]] = [:]
    guard ids.count > 1 else { return BracketResult(champ: ids.first, lostTo: lostTo) }
    let root = Node(ids[...], depth: 0)
    let levels = levelsOf(root)
    for d in levels.indices.reversed() {
        for node in levels[d] {
            guard let a = node.left?.winner, let b = node.right?.winner else { continue }
            var local = ctx
            local.kind = .bracket
            local.round = ctx.totalRounds - d
            local.decidesAlpha = d == 0
            let winner = try compare(a, b, local) > 0 ? a : b
            node.winner = winner
            lostTo[winner, default: []].append(winner == a ? b : a)
        }
    }
    return BracketResult(champ: root.winner, lostTo: lostTo)
}
private func compare(_ a: ID, _ b: ID, _ ctx: Context) throws(NeedAnswer) -> Int {
    guard let answer = ctx.store[pairKey(a, b)] else {
        throw NeedAnswer(ask: Ask(aId: a, bId: b, kind: ctx.kind, round: ctx.round,
                                  totalRounds: ctx.totalRounds, decidesAlpha: ctx.decidesAlpha,
                                  allowTie: !ctx.decidesAlpha && ctx.kind != .bracket))
    }
    switch answer {
    case .tie: return 0
    case .winner(let winner): return winner == a ? 1 : -1
    }
}
