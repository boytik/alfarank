import Foundation

struct ChallengeItem: Codable, Equatable, Sendable {
    var n: String
    var e: String?
}
struct ChallengePayload: Codable, Equatable, Sendable {
    var v = 1
    var t = "c"
    var title: String
    var emoji: String
    var name: String
    var items: [ChallengeItem]
}
/// Wire format: [first index, second index, winning side (0/1), or null for a tie].
struct IndexedDuel: Codable, Equatable, Sendable {
    var a: Int
    var b: Int
    var winnerSide: Int?
    init(a: Int, b: Int, winnerSide: Int?) {
        self.a = a; self.b = b; self.winnerSide = winnerSide
    }
    init(from decoder: Decoder) throws {
        var values = try decoder.unkeyedContainer()
        a = try values.decode(Int.self)
        b = try values.decode(Int.self)
        winnerSide = try values.decodeIfPresent(Int.self)
        guard values.isAtEnd, values.count == 3 else { throw ShareCodecError.invalidPayload }
    }
    func encode(to encoder: Encoder) throws {
        var values = encoder.unkeyedContainer()
        try values.encode(a)
        try values.encode(b)
        try values.encode(winnerSide)
    }
}
struct ResultPayload: Codable, Equatable, Sendable {
    var v = 1
    var t = "r"
    var title: String
    var emoji: String
    var name: String
    var key: String
    var order: [Int]
    var duels: [IndexedDuel]
}
enum SharePayload: Equatable, Sendable {
    case challenge(ChallengePayload)
    case result(ResultPayload)
}
enum ShareCodecError: Error, Equatable {
    case tooLong
    case invalidPayload
    case unsupportedPrefix
    case unsupportedVersion
}
enum ShareCodec {
    static let maxCodeLength = 4095
    static let maxItems = 24
    private struct Header: Decodable {
        let v: Int
        let t: String
    }
    static func encode(_ payload: SharePayload) throws -> String {
        let bytes: Data
        switch payload {
        case .challenge(let value):
            try validate(value)
            bytes = try canonicalJSON(value)
        case .result(let value):
            try validate(value)
            bytes = try canonicalJSON(value)
        }
        let code = "0." + base64url(bytes)
        guard code.utf8.count <= maxCodeLength else { throw ShareCodecError.tooLong }
        return code
    }
    static func decode(_ input: String) throws -> SharePayload {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let route: String?
        let code: String
        if trimmed.hasPrefix("alpharank://c/") {
            route = "c"; code = String(trimmed.dropFirst("alpharank://c/".count))
        } else if trimmed.hasPrefix("alpharank://r/") {
            route = "r"; code = String(trimmed.dropFirst("alpharank://r/".count))
        } else { route = nil; code = trimmed }
        guard code.utf8.count <= maxCodeLength else { throw ShareCodecError.tooLong }
        guard code.hasPrefix("0.") else { throw ShareCodecError.unsupportedPrefix }
        let body = String(code.dropFirst(2))
        guard !body.isEmpty, body.utf8.allSatisfy({
            (65...90).contains($0) || (97...122).contains($0) || (48...57).contains($0) || $0 == 45 || $0 == 95
        }) else { throw ShareCodecError.invalidPayload }
        var standard = body.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        standard += String(repeating: "=", count: (4 - standard.count % 4) % 4)
        guard let data = Data(base64Encoded: standard), base64url(data) == body else { throw ShareCodecError.invalidPayload }
        let decoder = JSONDecoder()
        guard let head = try? decoder.decode(Header.self, from: data) else { throw ShareCodecError.invalidPayload }
        guard head.v == 1 else { throw ShareCodecError.unsupportedVersion }
        guard route == nil || route == head.t else { throw ShareCodecError.invalidPayload }
        switch head.t {
        case "c":
            guard let value = try? decoder.decode(ChallengePayload.self, from: data) else { throw ShareCodecError.invalidPayload }
            try validate(value)
            return .challenge(value)
        case "r":
            guard let value = try? decoder.decode(ResultPayload.self, from: data) else { throw ShareCodecError.invalidPayload }
            try validate(value)
            return .result(value)
        default: throw ShareCodecError.invalidPayload
        }
    }
    static func link(_ payload: SharePayload) throws -> String {
        let route: String
        switch payload {
        case .challenge: route = "c"
        case .result: route = "r"
        }
        let url = "alpharank://\(route)/" + (try encode(payload))
        guard url.utf8.count <= maxCodeLength else { throw ShareCodecError.tooLong }
        return url
    }
    static func key(_ challenge: ChallengePayload) throws -> String {
        try validate(challenge)
        let bytes = try canonicalJSON(challenge)
        var hash: UInt32 = 2_166_136_261
        for byte in bytes { hash = (hash ^ UInt32(byte)) &* 16_777_619 }
        return String(format: "%08x", hash)
    }
    private static func canonicalJSON<T: Encodable>(_ value: T) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(value)
    }
    private static func base64url(_ bytes: Data) -> String {
        bytes.base64EncodedString().replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }
    private static func validate(_ value: ChallengePayload) throws {
        guard value.v == 1 else { throw ShareCodecError.unsupportedVersion }
        guard value.t == "c", (1...40).contains(value.title.count), (2...maxItems).contains(value.items.count),
              value.items.allSatisfy({ (1...32).contains($0.n.count) && !$0.n.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }),
              Set(value.items.map { $0.n.lowercased() }).count == value.items.count else {
            throw ShareCodecError.invalidPayload
        }
    }
    private static func validate(_ value: ResultPayload) throws {
        guard value.v == 1 else { throw ShareCodecError.unsupportedVersion }
        let count = value.order.count
        guard value.t == "r", (1...40).contains(value.title.count), (2...maxItems).contains(count),
              value.key.utf8.count == 8,
              value.key.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }),
              Set(value.order) == Set(0..<count),
              value.duels.allSatisfy({ d in
                  (0..<count).contains(d.a) && (0..<count).contains(d.b) && d.a != d.b
                    && (d.winnerSide == nil || d.winnerSide == 0 || d.winnerSide == 1)
              })
        else { throw ShareCodecError.invalidPayload }
    }
}
