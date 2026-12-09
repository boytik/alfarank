import XCTest
@testable import AlphaRank

final class TiersTests: XCTestCase {
    func testReferenceCounts() {
        let examples = [0:[0,0,0,0],1:[1,0,0,0],2:[1,1,0,0],3:[1,1,1,0],4:[1,1,1,1],5:[1,2,1,1],8:[2,2,2,2],10:[2,3,3,2],16:[3,5,5,3],20:[4,6,6,4],32:[6,10,10,6]]
        for (n, expected) in examples { XCTAssertEqual(tierCounts(n), expected) }
        for n in 0...200 {
            let counts = tierCounts(n)
            XCTAssertEqual(counts.reduce(0,+), n)
            if n >= 4 { XCTAssertTrue(counts.allSatisfy { $0 >= 1 }) }
        }
    }
    func testTierOfPosition() {
        let cuts = [3,5,5,3]
        XCTAssertEqual(tierOf(position: 1, cuts: cuts), .s)
        XCTAssertEqual(tierOf(position: 3, cuts: cuts), .s)
        XCTAssertEqual(tierOf(position: 4, cuts: cuts), .a)
        XCTAssertEqual(tierOf(position: 9, cuts: cuts), .b)
        XCTAssertEqual(tierOf(position: 14, cuts: cuts), .c)
        XCTAssertNil(tierOf(position: 17, cuts: cuts))
        XCTAssertNil(tierOf(position: 0, cuts: cuts))
        XCTAssertNil(tierOf(position: 1, cuts: [1]))
        XCTAssertNil(tierOf(position: 1, cuts: [-1,2,3,4]))
        XCTAssertEqual(tierOf(position: 2, cuts: [1,0,1,0]), .b)
    }
    func testManualCutsShift() {
        let cuts = [3,5,5,3]
        XCTAssertEqual(tierCutsAfterInsertion(cuts, position: 1), [4,5,5,3])
        XCTAssertEqual(tierCutsAfterInsertion(cuts, position: 4), [3,6,5,3])
        XCTAssertEqual(tierCutsAfterInsertion(cuts, position: 17), [3,5,5,4])
        XCTAssertEqual(tierCutsAfterInsertion([0,0,0,0], position: 1), [1,0,0,0])
        XCTAssertNil(tierCutsAfterInsertion(cuts, position: 18))
        XCTAssertNil(tierCutsAfterInsertion([1], position: 1))
        XCTAssertEqual(tierCutsAfterRemoval(cuts, position: 9), [3,5,4,3])
        XCTAssertEqual(tierCutsAfterRemoval([1,6,2,1], position: 1), tierCounts(9))
        XCTAssertNil(tierCutsAfterRemoval(cuts, position: 17))
    }
}
