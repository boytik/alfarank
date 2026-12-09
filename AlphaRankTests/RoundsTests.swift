import XCTest
@testable import AlphaRank

final class RoundsTests: XCTestCase {
    func testBalancedRoundNames() {
        XCTAssertEqual(roundName(n: 2, round: 1), .final)
        XCTAssertEqual((1...2).map { roundName(n: 4, round: $0) }, [.semifinals, .final])
        XCTAssertEqual((1...3).map { roundName(n: 8, round: $0) }, [.quarterfinals, .semifinals, .final])
        XCTAssertEqual((1...4).map { roundName(n: 16, round: $0) }, [.roundOf(16), .quarterfinals, .semifinals, .final])
        XCTAssertEqual((1...5).map { roundName(n: 32, round: $0) }, [.roundOf(32), .roundOf(16), .quarterfinals, .semifinals, .final])
        XCTAssertEqual(roundName(n: 64, round: 1), .roundOf(64))
    }
    func testNumberedRoundNames() {
        for round in 1...4 {
            XCTAssertEqual(roundName(n: 10, round: round), .numbered(round: round, total: 4))
        }
        XCTAssertEqual(roundName(n: 8, round: 1, goal: .podium), .numbered(round: 1, total: 3))
        XCTAssertEqual(roundName(n: 0, round: 0), .numbered(round: 0, total: 0))
        XCTAssertEqual(roundName(n: 8, round: 4), .numbered(round: 4, total: 3))
    }
}
