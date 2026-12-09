#!/usr/bin/env swift
import Foundation

struct Catalog: Decodable {
    let sourceLanguage: String
    let strings: [String: Entry]
    struct Entry: Decodable {
        let localizations: [String: Localization]?
    }
    struct Localization: Decodable {
        let stringUnit: Unit?
        let variations: [String: [String: Localization]]?
    }
    struct Unit: Decodable { let value: String }
}
func complete(_ localization: Catalog.Localization) -> Bool {
    if let unit = localization.stringUnit { return !unit.value.isEmpty }
    guard let variations = localization.variations, !variations.isEmpty else { return false }
    return variations.values.allSatisfy { !$0.isEmpty && $0.values.allSatisfy(complete) }
}
let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let resources = root.appendingPathComponent("AlphaRank/Resources")
let decoder = JSONDecoder()
var keys = Set<String>()
var errors: [String] = []
for name in ["Localizable", "InfoPlist"] {
    let url = resources.appendingPathComponent(name + ".xcstrings")
    let catalog = try decoder.decode(Catalog.self, from: Data(contentsOf: url))
    if catalog.sourceLanguage != "en" { errors.append("\(name): source language must be en") }
    for (key, entry) in catalog.strings {
        if let english = entry.localizations?["en"], complete(english) {} else {
            errors.append("\(name): missing English value for \(key)")
        }
    }
    if name == "Localizable" { keys = Set(catalog.strings.keys) }
}
let pattern = #"\b(?:Text|Button|Label|Picker|TextField|LocalizedStringKey|localized|String\(localized:|navigationTitle|alert|accessibilityLabel|page)\s*\(\s*"([^"\n]+)""#
let regex = try NSRegularExpression(pattern: pattern)
if let enumerator = FileManager.default.enumerator(at: root.appendingPathComponent("AlphaRank"), includingPropertiesForKeys: nil) {
    for case let url as URL in enumerator where url.pathExtension == "swift" {
        let source = try String(contentsOf: url, encoding: .utf8)
        for match in regex.matches(in: source, range: NSRange(source.startIndex..., in: source)) {
            guard let range = Range(match.range(at: 1), in: source) else { continue }
            let key = String(source[range])
            if !keys.contains(key) { errors.append("\(url.lastPathComponent): missing catalog key \(key)") }
        }
    }
}
if !errors.isEmpty {
    errors.forEach { print($0) }
    exit(1)
}
print("Localization check passed: \(keys.count) UI keys")
