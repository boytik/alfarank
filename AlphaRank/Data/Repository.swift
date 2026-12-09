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
    func makeBackup(data: AppData, includePhotos: Bool) async throws -> Data {
        var pictures: [String: Data]? = includePhotos ? [:] : nil
        if includePhotos {
            let keys = Set(data.lists.flatMap { $0.items.compactMap(\.photo) })
            for key in keys { if let bytes = try await photos.get(key) { pictures?[key] = bytes } }
        }
        return try JSONEncoder().encode(BackupEnvelope(data: data, exportedAt: Int64(Date().timeIntervalSince1970 * 1000), photos: pictures))
    }
    func readBackup(_ url: URL) throws -> BackupEnvelope {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard size <= 256 * 1024 * 1024 else { throw RepositoryError.invalidSchema }
        return try BackupEnvelope.decode(Data(contentsOf: url, options: .mappedIfSafe))
    }
    func restoreBackup(_ backup: BackupEnvelope) async throws -> AppData {
        try backup.validate()
        var candidate = backup.appData
        candidate.onboarding = OnboardingState(step: 5, done: true)
        var mapping: [String: String] = [:]
        var created: [String] = []
        do {
            for (key, bytes) in backup.photos ?? [:] {
                let restored = try await photos.restorePhoto(bytes, preferredKey: key)
                mapping[key] = restored.key
                if restored.created { created.append(restored.key) }
            }
            for listIndex in candidate.lists.indices {
                for itemIndex in candidate.lists[listIndex].items.indices {
                    let key = candidate.lists[listIndex].items[itemIndex].photo
                    candidate.lists[listIndex].items[itemIndex].photo = key.flatMap { mapping[$0] }
                }
            }
            try save(candidate)
        } catch {
            for key in created { try? await photos.remove(key) }
            throw error
        }
        // Only collect old files after the new snapshot is durable.
        if (try? recoveryFiles().isEmpty) == true, let keys = try? await photos.list() {
            let used = Set(mapping.values)
            for key in keys where !used.contains(key) { try? await photos.remove(key) }
        }
        return candidate
    }
    func storageBytes() -> Int64 {
        guard let iterator = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey]) else { return 0 }
        var total: Int64 = 0
        for case let url as URL in iterator {
            if let values = try? url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]), values.isRegularFile == true {
                total += Int64(values.fileSize ?? 0)
            }
        }
        return total
    }
    func eraseAll() async throws {
        // Never remove referenced files unless the empty snapshot has saved.
        try save(AppData())
        for key in try await photos.list() { try await photos.remove(key) }
        if FileManager.default.fileExists(atPath: recoveryDirectory.path) { try FileManager.default.removeItem(at: recoveryDirectory) }
    }
    func reset() throws { try save(AppData()) }
}
