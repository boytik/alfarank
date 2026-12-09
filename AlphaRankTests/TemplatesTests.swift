import XCTest
@testable import AlphaRank

final class TemplatesTests: XCTestCase {
    func testCatalogSizeUniqueIdentifiersAndContentLimits() {
        XCTAssertEqual(rankTemplates.count,18)
        XCTAssertEqual(Set(rankTemplates.map(\.id)).count,18)
        XCTAssertEqual(Set(rankTemplates.map(\.title)).count,18)
        for template in rankTemplates {
            XCTAssertFalse(template.title.isEmpty)
            XCTAssertEqual(template.items.count,12,template.title)
            XCTAssertEqual(Set(template.items.map { $0.name.lowercased() }).count,12,template.title)
            XCTAssertTrue(template.items.allSatisfy { (1...40).contains($0.name.count) }, template.title)
            XCTAssertTrue(CategoryId.allCases.contains(template.category))
            XCTAssertEqual(template.estimatedDuels,maxDuels(12))
            let images = [template.emoji] + template.items.compactMap(\.emoji)
            XCTAssertFalse(images.flatMap(\.unicodeScalars).contains { (0x1F1E6...0x1F1FF).contains($0.value) })
        }
    }
    func testCanonicalTitlesAndDocumentExamples() throws {
        XCTAssertEqual(rankTemplates.map(\.title), [
            "Pizza Toppings","Ice Cream Flavors","Fast Food Chains","World Cuisines","Drinks","Halloween Candy",
            "Movies of the 90s","Holiday Movies","Binge-worthy TV Shows","Superheroes","Music Genres","Football Legends",
            "NBA All-Time Greats","Video Game Classics","Dog Breeds","Dream Destinations","Ways to Spend a Summer Day","Car Brands"
        ])
        let pizza = try XCTUnwrap(rankTemplates.first { $0.id == "pizza-toppings" })
        XCTAssertEqual(pizza.items.map(\.name), ["Pepperoni","Mushrooms","Extra cheese","Olives","Pineapple","Bacon","Jalapeños","Basil","Onions","Sausage","Spinach","Anchovies"])
        let cuisines = try XCTUnwrap(rankTemplates.first { $0.id == "world-cuisines" })
        XCTAssertEqual(cuisines.items.first, TemplateItem(name:"Italian",emoji:"🍝"))
        XCTAssertEqual(cuisines.items.last, TemplateItem(name:"Lebanese",emoji:"🧆"))
    }
}
