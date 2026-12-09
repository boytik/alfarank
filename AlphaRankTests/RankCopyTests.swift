import XCTest
@testable import AlphaRank
final class RankCopyTests:XCTestCase {
    func testExplicitEnglishAndRussianDoNotFollowDeviceLocale() {
        let en=Locale(identifier:"en"),ru=Locale(identifier:"ru")
        XCTAssertEqual(RankCopy.localized("Untitled list",locale:en),"Untitled list")
        XCTAssertEqual(RankCopy.localized("Untitled list",locale:ru),"Без названия")
        XCTAssertEqual(RankCopy.rankRow(1,name:"Пицца",tier:.s,locale:en),"Number 1, Пицца, tier S")
        XCTAssertEqual(RankCopy.rankRow(1,name:"Pizza",tier:.s,locale:ru),"Место 1, Pizza, тир S")
        XCTAssertEqual(RankCopy.rankingSummary(items:8,duels:15,timeMs:60000,locale:en),"8 items · 15 duels · 1 min")
    }
}
