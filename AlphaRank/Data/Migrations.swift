import Foundation

enum RepositoryError: Error, Equatable {
    case unsupportedVersion(Int)
    case invalidSchema
}
enum Migrations {
    private struct Version: Decodable { let schemaVersion: Int }
    static func decode(_ bytes: Data) throws -> AppData {
        let decoder = JSONDecoder()
        let version = try decoder.decode(Version.self, from: bytes).schemaVersion
        guard version == 1 else { throw RepositoryError.unsupportedVersion(version) }
        let data = try decoder.decode(AppData.self, from: bytes)
        try validate(data)
        return data
    }
    static func validate(_ data: AppData) throws {
        guard data.schemaVersion == 1 else { throw RepositoryError.unsupportedVersion(data.schemaVersion) }
        guard [2, 3, 5].contains(data.settings.blitzSeconds),
              (0...5).contains(data.onboarding.step),
              data.lists.allSatisfy({ $0.tierCuts == nil || $0.tierCuts?.count == 4 })
        else { throw RepositoryError.invalidSchema }
    }
}
