import Foundation

actor DataRepository {
    private let root: URL
    nonisolated let photos: PhotoStore
    private var file: URL { root.appendingPathComponent("app-data.json") }
    init(root: URL = URL.applicationSupportDirectory.appendingPathComponent("AlphaRank", isDirectory: true)) {
        self.root = root
        photos = PhotoStore(root: root)
    }
    private func prepare() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        var folder = root
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
    }
    func load() throws -> AppData {
        try prepare()
        guard FileManager.default.fileExists(atPath: file.path) else { return AppData() }
        let bytes = try Data(contentsOf: file)
        do { return try Migrations.decode(bytes) }
        catch {
            if case RepositoryError.unsupportedVersion = error { throw error }
            let recovery = root.appendingPathComponent("Recovery", isDirectory: true)
            try FileManager.default.createDirectory(at: recovery, withIntermediateDirectories: true)
            try bytes.write(to: recovery.appendingPathComponent(UUID().uuidString + ".json"), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            throw error
        }
    }
    func save(_ data: AppData) throws {
        try Migrations.validate(data)
        try prepare()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(data).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
    func export() throws -> Data { try JSONEncoder().encode(load()) }
    func importData(_ bytes: Data) throws -> AppData {
        let candidate = try Migrations.decode(bytes)
        try save(candidate)
        return candidate
    }
    func reset() throws { try save(AppData()) }
}
