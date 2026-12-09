import XCTest
@testable import AlphaRank

final class ShareCodecTests: XCTestCase {
    private let challenge = ChallengePayload(title:"A/B", emoji:"🍕", name:"Alex", items:[ChallengeItem(n:"Pizza",e:"🍕"),ChallengeItem(n:"Sushi")])
    func testRoundTripAndKey() throws {
        let payload = SharePayload.challenge(challenge)
        let encoded = try ShareCodec.encode(payload)
        XCTAssertTrue(encoded.hasPrefix("0."))
        XCTAssertFalse(encoded.contains("="))
        XCTAssertEqual(try ShareCodec.decode(encoded), payload)
        XCTAssertEqual(try ShareCodec.decode(ShareCodec.link(payload)), payload)
        XCTAssertEqual(try ShareCodec.key(challenge), "91cc695b")
        var result = ResultPayload(title:"A/B",emoji:"🍕",name:"Alex",key:try ShareCodec.key(challenge),order:[1,0],duels:[IndexedDuel(a:0,b:1,winnerSide:1),IndexedDuel(a:1,b:0,winnerSide:nil)])
        XCTAssertEqual(try ShareCodec.decode(ShareCodec.link(.result(result))), .result(result))
        result.order = [0,0]
        XCTAssertThrowsError(try ShareCodec.encode(.result(result)))
    }
    func testInvalidPrefixesPayloadsAndBounds() throws {
        let code = try ShareCodec.encode(.challenge(challenge))
        for bad in ["1."+code.dropFirst(2),"2."+code.dropFirst(2),"0.","0.!!!!",String(code.dropLast(8)),"alpharank://r/"+code,"0."+String(repeating:"a",count:4094)] {
            XCTAssertThrowsError(try ShareCodec.decode(bad), bad)
        }
        var bad = challenge
        bad.v = 2
        XCTAssertThrowsError(try ShareCodec.encode(.challenge(bad)))
        bad = challenge; bad.items = (0..<25).map { ChallengeItem(n:"Item \($0)") }
        XCTAssertThrowsError(try ShareCodec.encode(.challenge(bad)))
        bad = challenge; bad.items[0].n = String(repeating:"a",count:33)
        XCTAssertThrowsError(try ShareCodec.encode(.challenge(bad)))
        bad = challenge; bad.title = String(repeating:"a",count:41)
        XCTAssertThrowsError(try ShareCodec.encode(.challenge(bad)))
        bad = challenge; bad.name = String(repeating:"x",count:4096)
        XCTAssertThrowsError(try ShareCodec.encode(.challenge(bad)))
        var result = ResultPayload(title:"A/B",emoji:"🍕",name:"Alex",key:try ShareCodec.key(challenge),order:[0,1],duels:[IndexedDuel(a:0,b:2,winnerSide:1)])
        XCTAssertThrowsError(try ShareCodec.encode(.result(result)))
        result.duels = [IndexedDuel(a:0,b:1,winnerSide:2)]
        XCTAssertThrowsError(try ShareCodec.encode(.result(result)))
    }
    func testReferenceWorstCaseLinkLength() throws {
        let items = (0..<24).map { i in ChallengeItem(n:String(repeating:"a",count:30)+String(format:"%02d",i),e:["🍕","🍔","🌮","🍣","🍩","🌭"][i%6]) }
        let payload = ChallengePayload(title:String(repeating:"x",count:40),emoji:"🍕",name:"Alex",items:items)
        let link = try ShareCodec.link(.challenge(payload))
        XCTAssertLessThanOrEqual(link.count,2000)
        XCTAssertEqual(try ShareCodec.decode(link),.challenge(payload))
    }
    func testMalformedJSONFields() {
        for json in ["{}",#"{"v":2,"t":"c"}"#,#"{"v":1,"t":"z"}"#,#"{"v":1,"t":"c","items":[]}"#,
                     #"{"v":1,"t":"r","title":"T","emoji":"","name":"","key":"12345678","order":[0,1],"duels":[[0,1]]}"#] {
            let code = "0."+Data(json.utf8).base64EncodedString().replacingOccurrences(of:"+",with:"-").replacingOccurrences(of:"/",with:"_").replacingOccurrences(of:"=",with:"")
            XCTAssertThrowsError(try ShareCodec.decode(code))
        }
    }
}
