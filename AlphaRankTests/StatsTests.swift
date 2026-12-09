import XCTest
@testable import AlphaRank

final class StatsTests: XCTestCase {
    private func duel(_ a: String, _ b: String, _ winner: String?, _ ms: Int, voided: Bool = false) -> Duel {
        Duel(id: a+b, aId: a, bId: b, winnerId: winner, decisionMs: ms, mode: .classic, kind: .rank, round: 1, voided: voided)
    }
    private func list() -> RankList {
        let items = (1...16).map { Item(id:"i\($0)", name:"Item \($0)", seed:$0, createdAt:1) }
        var list = RankList(title:"Fixed", emoji:"", category:.other, items:items)
        list.order = ["i5","i2","i3","i4","i1"] + (6...16).map { "i\($0)" }
        list.duels = [duel("i5","i1","i5",4000),duel("i2","i5","i5",500),duel("i3","i5",nil,1000),
                      duel("i1","i3","i3",700),duel("i4","i5","i4",900),duel("i5","i6","i6",9000,voided:true)]
        list.undos = 2
        list.completedAt = 10
        return list
    }
    func testFixedStatistics() {
        let input = list()
        let stats = listStats(input)
        XCTAssertEqual(stats.biggestUpset, PositionChange(itemID:"i5",seed:5,position:1))
        XCTAssertEqual(stats.biggestFall, PositionChange(itemID:"i1",seed:1,position:5))
        XCTAssertEqual(stats.seedAccuracy, 113.0/120.0, accuracy:0.000001)
        XCTAssertEqual(stats.hardestCall, input.duels[0])
        XCTAssertEqual(stats.fastestPick, input.duels[1])
        XCTAssertEqual(stats.championRecord, Record(wins:2,losses:1,ties:1))
        XCTAssertEqual(stats.duels, 5)
        XCTAssertEqual(stats.ties, 1)
        XCTAssertEqual(stats.undos, 2)
        XCTAssertEqual(stats.timeMs, 7100)
        XCTAssertEqual(records(input.duels)["i3"], Record(wins:1,losses:0,ties:1))
    }
    func testHiddenMetricsAndOriginalItems() {
        var input = list()
        input.duels = [duel("i1","i2","i1",200)]
        input.order = (1...16).map { "i\($0)" }
        input.items.append(Item(id:"new",name:"New",seed:17,createdAt:11))
        input.order.append("new")
        let stats = listStats(input)
        XCTAssertNil(stats.biggestUpset)
        XCTAssertNil(stats.biggestFall)
        XCTAssertNil(stats.hardestCall)
        XCTAssertNil(stats.fastestPick)
        XCTAssertEqual(stats.seedAccuracy, 1)
        input.order = []
        XCTAssertEqual(listStats(input).championRecord, Record())
        XCTAssertEqual(listStats(input).seedAccuracy, 1)
    }
    func testContendersHalfwayAndScores() {
        let input = list()
        XCTAssertEqual(contendersSoFar(items:input.items,duels:input.duels,estimatedTotal:11), Contenders(top:nil,remaining:6))
        let result = contendersSoFar(items:input.items,duels:input.duels,estimatedTotal:10)
        XCTAssertEqual(result.remaining, 5)
        XCTAssertEqual(result.top, [Contender(id:"i5",score:2.5), Contender(id:"i3",score:1.5), Contender(id:"i4",score:1)])
        XCTAssertNil(contendersSoFar(items:[],duels:[],estimatedTotal:0).top)
    }
}
