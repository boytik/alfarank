import XCTest
@testable import AlphaRank

final class TextTests: XCTestCase {
    func testSeparatorsAndMarkers() {
        for input in ["Pizza\nBurger\nSushi", "Pizza, Burger, Sushi", "Pizza; Burger; Sushi", "1. Pizza\n2) Burger\n- Sushi", "(1) Pizza\na) Burger\n• Sushi", "* Pizza\n· Burger\n- Sushi"] {
            XCTAssertEqual(parseList(input).items.map(\.name), ["Pizza","Burger","Sushi"], input)
        }
        XCTAssertEqual(parseList("Pizza, Burger\nSushi").items.map(\.name), ["Pizza, Burger", "Sushi"])
        XCTAssertEqual(parseList("Pizza\r\nBurger").items.map(\.name), ["Pizza","Burger"])
    }
    func testLeadingEmojiAndNormalization() {
        XCTAssertEqual(parseList("🍕 Pizza\n👨‍👩‍👧‍👦 Family\n1️⃣ One\n 2 apples\n☀️ Sun").items, [
            ParsedItem(name:"Pizza", emoji:"🍕"), ParsedItem(name:"Family",emoji:"👨‍👩‍👧‍👦"),
            ParsedItem(name:"One",emoji:"1️⃣"), ParsedItem(name:"2 apples",emoji:nil),
            ParsedItem(name:"Sun",emoji:"☀️")
        ])
        XCTAssertEqual(normalizedItemName("  Extra   cheese  "), "Extra cheese")
        XCTAssertEqual(normalizedItemName(String(repeating: "я", count: 41)).count, 40)
        XCTAssertTrue(parseList("🍕").items.isEmpty)
    }
    func testDuplicatesAndEmpty() {
        let parsed = parseList("  Pizza  \npizza\n🍕 PIZZA\n\nBurger\n   ", existingNames:["burger"])
        XCTAssertEqual(parsed.items, [ParsedItem(name:"Pizza",emoji:nil)])
        XCTAssertEqual(parsed.duplicatesSkipped, 3)
        XCTAssertEqual(parseList("").items.count, 0)
    }
    func testLimits() {
        let long = parseList(String(repeating:"x",count:81) + "\n" + String(repeating:"y",count:41))
        XCTAssertEqual(long.paragraphsSkipped, 1)
        XCTAssertEqual(long.items.first?.name.count, 40)
        let many = (1...70).map { "Item \($0)" }.joined(separator:"\n")
        XCTAssertEqual(parseList(many).items.count, 64)
        XCTAssertEqual(parseList(many).overLimit, 6)
        XCTAssertEqual(parseList(many, existingCount:63).items.count, 1)
        XCTAssertEqual(parseList(many, existingCount:64).overLimit, 70)
    }
}
