import Foundation

actor DataRepository {
    private let root: URL
    nonisolated let photos: PhotoStore
    nonisolated let dataURL: URL
    private var file: URL { dataURL }
    private var recoveryDirectory: URL { root.appendingPathComponent("Recovery", isDirectory: true) }
    init(root: URL = URL.applicationSupportDirectory.appendingPathComponent("AlphaRank", isDirectory: true)) {
        self.root = root
        photos = PhotoStore(root: root)
        dataURL = root.appendingPathComponent("app-data.json")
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
            try FileManager.default.createDirectory(at: recoveryDirectory, withIntermediateDirectories: true)
            let stamp = Int64(Date().timeIntervalSince1970 * 1000)
            let backup = recoveryDirectory.appendingPathComponent("\(stamp)-\(UUID().uuidString).json")
            // Preserve the original bytes before any attempt to replace them.
            try bytes.write(to: backup, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            let fresh = AppData()
            try save(fresh)
            return fresh
        }
    }
    func save(_ data: AppData) throws {
        try Migrations.validate(data)
        try prepare()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(data).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
    func recoveryFiles() throws -> [URL] {
        guard FileManager.default.fileExists(atPath: recoveryDirectory.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(at: recoveryDirectory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent > $1.lastPathComponent }
    }
    func existingDataURL() -> URL? { FileManager.default.fileExists(atPath: file.path) ? file : nil }
    func export() throws -> Data { try JSONEncoder().encode(load()) }
    func importData(_ bytes: Data) throws -> AppData {
        let candidate = try Migrations.decode(bytes)
        try save(candidate)
        return candidate
    }
    func reset() throws { try save(AppData()) }
}
