import Foundation

struct ParsedItem: Equatable, Sendable {
    let name: String
    let emoji: String?
}
struct ParsedList: Equatable, Sendable {
    var items: [ParsedItem] = []
    var duplicatesSkipped = 0
    var overLimit = 0
    var paragraphsSkipped = 0
}

/// Used by both the list editor and the bulk-paste parser.
func normalizedItemName(_ raw: String) -> String {
    String(raw.split(whereSeparator: \.isWhitespace).joined(separator: " ").prefix(40))
}
private func isLeadingEmoji(_ character: Character) -> Bool {
    let scalars = character.unicodeScalars
    return scalars.contains(where: { $0.properties.isEmojiPresentation })
        || (scalars.contains(where: { $0.value == 0xFE0F || $0.value == 0x20E3 })
            && scalars.contains(where: { $0.properties.isEmoji }))
}
func parseList(_ text: String, existingNames: [String] = [], existingCount: Int? = nil) -> ParsedList {
    let marker = #"^\s*(?:[-*•·]\s*|\d+[.)]\s*|\(\d+\)\s*|[A-Za-z]\)\s*)"#
    var lines = text.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    if lines.count == 1, lines[0].contains(",") || lines[0].contains(";") {
        lines = lines[0].components(separatedBy: CharacterSet(charactersIn: ",;"))
    }
    var used = Set(existingNames.map { normalizedItemName($0).lowercased() })
    let capacity = max(0, 64 - max(0, existingCount ?? existingNames.count))
    var result = ParsedList()
    for line in lines {
        let stripped = line.replacingOccurrences(of: marker, with: "", options: .regularExpression)
        let collapsed = stripped.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard !collapsed.isEmpty else { continue }
        // Test the paragraph limit before truncating the accepted name to 40.
        guard collapsed.count <= 80 else { result.paragraphsSkipped += 1; continue }
        var emoji: String?
        var body = collapsed
        if let first = body.first, isLeadingEmoji(first) {
            emoji = String(first)
            body.removeFirst()
        }
        let name = normalizedItemName(body)
        guard !name.isEmpty else { continue }
        guard used.insert(name.lowercased()).inserted else { result.duplicatesSkipped += 1; continue }
        guard result.items.count < capacity else { result.overLimit += 1; continue }
        result.items.append(ParsedItem(name: name, emoji: emoji))
    }
    return result
}
