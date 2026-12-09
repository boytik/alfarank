import XCTest
@testable import AlphaRank

final class CompareTests: XCTestCase {
    func testMatchAllPairsAndDisagreements() {
        let result = compareRankings(["A","B","C","D"],["A","D","B","C"])
        XCTAssertEqual(result.matchPercent, 67)
        XCTAssertTrue(result.sameAlpha)
        XCTAssertEqual(result.commonCount,4)
        XCTAssertEqual(result.verdict,.friendlyRivalry)
        XCTAssertEqual(result.disagreements,[Disagreement(item:"D",firstPosition:4,secondPosition:2),Disagreement(item:"B",firstPosition:2,secondPosition:3),Disagreement(item:"C",firstPosition:3,secondPosition:4)])
    }
    func testCommonNamesAndAlpha() {
        let result = compareRankings(["Alone","Pizza","Sushi","Burger"],["pizza","Sushi","Extra","Burger"],caseInsensitive:true)
        XCTAssertEqual(result.commonCount,3)
        XCTAssertEqual(result.matchPercent,100)
        XCTAssertFalse(result.sameAlpha)
        XCTAssertTrue(result.disagreements.isEmpty)
        XCTAssertEqual(compareRankings(["a"],["b"]).matchPercent,0)
        XCTAssertEqual(compareRankings(["a"],["a"]).matchPercent,100)
        XCTAssertEqual(compareRankings(["a","b"],["b","a"]).matchPercent,0)
    }
    func testVerdictThresholds() {
        for (score, expected) in [(100,TasteVerdict.twinTaste),(90,.twinTaste),(89,.greatMinds),(70,.greatMinds),(69,.friendlyRivalry),(50,.friendlyRivalry),(49,.debatableTaste),(30,.debatableTaste),(29,.oppositesAttract),(0,.oppositesAttract)] {
            XCTAssertEqual(TasteVerdict(matchPercent:score),expected)
        }
    }
    private func d(_ a: ID, _ b: ID, _ w: ID?, voided: Bool = false) -> Duel {
        Duel(aId:a,bId:b,winnerId:w,decisionMs:1,mode:.classic,kind:.rank,round:1,voided:voided)
    }
    func testAgreedLatestDuelsAndSharedSeed() {
        let ab = d("a","b","b"), ac = d("a","c",nil), bc = d("b","c","b")
        let first = [d("a","b","a"),ab,ac,bc,d("a","c","a",voided:true)]
        let second = [d("b","a","b"),d("c","a",nil),d("b","c","c")]
        XCTAssertEqual(agreedDuels(first,second),[ab,ac])
        XCTAssertEqual(sharedSeed(["a","b","c"],["b","a","c"],seedOrder:["b","a","c","d"]),["b","a","c"])
    }
}
