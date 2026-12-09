import XCTest
@testable import AlphaRank

@MainActor final class RematchActionsTests: XCTestCase {
    func testRematchSameAndChangedOnlyAskWinnerPairs() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let repo = DataRepository(root:root)
        let items = (1...8).map { Item(id:"i\($0)", name:"Item \($0)",seed:$0) }
        var list = RankList(id:"r",title:"Test",emoji:"",category:.other,status:.done,items:items,order:items.map(\.id),tierCuts:[2,2,2,2])
        list.duels = (1..<8).map { i in Duel(aId:"i\(i)",bId:"i\(i+1)",winnerId:"i\(i)",decisionMs:100,mode:.classic,kind:.rank,round:1) }
        var data = AppData(); data.lists=[list]; try await repo.save(data)
        let store = AppStore(repository:repo); await store.load()
        let same = await store.runRematch("r",item:"i8",opponent:"i5",winner:"i5",decisionMs:100,replaceManual:false)
        XCTAssertEqual(same,.same); XCTAssertEqual(store.list("r"),list)
        let result = await store.runRematch("r",item:"i8",opponent:"i5",winner:"i8",decisionMs:100,replaceManual:false)
        XCTAssertEqual(result,.pending(item:"i8",from:8))
        let resumed = AppStore(repository:repo); await resumed.load()
        var answers=0
        while case .ask(let ask)? = resumed.currentPlan("r") {
            XCTAssertTrue([ask.aId,ask.bId].contains("i8"))
            _ = await resumed.answer("r",top:ask.aId,bottom:ask.bId,winner:"i8",decisionMs:100)
            answers += 1; XCTAssertLessThanOrEqual(answers,3)
        }
        let final = try XCTUnwrap(resumed.list("r"))
        XCTAssertEqual(final.status,.done); XCTAssertEqual(final.order.first,"i8")
        XCTAssertEqual(final.order.filter{$0 != "i8"},list.order.filter{$0 != "i8"})
        XCTAssertEqual(final.tierCuts?.reduce(0,+),8)
        for duel in final.duels where !duel.voided {
            guard let win=duel.winnerId else { continue }
            let loss=duel.aId==win ? duel.bId : duel.aId
            XCTAssertLessThan(try XCTUnwrap(final.order.firstIndex(of:win)),try XCTUnwrap(final.order.firstIndex(of:loss)))
        }
    }
}
