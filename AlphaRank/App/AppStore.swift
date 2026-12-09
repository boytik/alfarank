import Foundation
import Observation

@MainActor @Observable
final class AppStore {
    private(set) var data = AppData()
    private(set) var loaded = false
    private(set) var loadFailed = false
    private(set) var saveFailed = false
    private(set) var mutationFailed = false
    private(set) var mutationBusy = false
    private(set) var storageFull = false
    private(set) var recoveryFiles: [URL] = []
    private(set) var rawDataURL: URL?
    var pendingDeletion: RankList?
    var achievementQueue: [AchievementID] = []
    @ObservationIgnored var deletionTask: Task<Void, Never>?
    @ObservationIgnored private let repository: DataRepository
    @ObservationIgnored private var pendingSave: Task<Void, Never>?
    init(repository: DataRepository? = nil) {
        if let repository { self.repository = repository; return }
        #if DEBUG
        if let token = ProcessInfo.processInfo.environment["ALPHARANK_TEST_STORE"], let uuid = UUID(uuidString:token) {
            self.repository = DataRepository(root:FileManager.default.temporaryDirectory.appendingPathComponent("AlphaRankTest-"+uuid.uuidString,isDirectory:true))
            return
        }
        #endif
        self.repository = DataRepository()
    }
    @ObservationIgnored let feedback = Feedback()
    var photos: PhotoStore { repository.photos }
    var sound: Bool {
        get { data.settings.sound }
        set { guard !mutationBusy else { return }; data.settings.sound = newValue; scheduleSave() }
    }
    var haptics: Bool {
        get { data.settings.haptics }
        set { guard !mutationBusy else { return }; data.settings.haptics = newValue; scheduleSave() }
    }
    var theme: Theme {
        get { data.settings.theme }
        set { guard !mutationBusy else { return }; data.settings.theme = newValue; scheduleSave() }
    }
    var language: Language {
        get { data.settings.language }
        set { guard !mutationBusy else { return }; data.settings.language = newValue; scheduleSave() }
    }
    var name: String {
        get { data.profile.name ?? "" }
        set { guard !mutationBusy else { return }; data.profile.name = newValue.isEmpty ? nil : newValue; scheduleSave() }
    }
    func load() async {
        guard !loaded else { return }
        do {
            data = try await repository.load()
            var upgraded = data
            backfillProfile(&upgraded)
            _ = unlockAchievements(&upgraded)
            if upgraded != data { try await repository.save(upgraded); data = upgraded }
            // Existing libraries predate onboarding; do not interrupt their users.
            if !data.onboarding.done && !data.lists.isEmpty {
                data.onboarding = OnboardingState(step: 5, done: true)
                try await repository.save(data)
            }
            recoveryFiles = try await repository.recoveryFiles()
            rawDataURL = await repository.existingDataURL()
            let referenced = Set(data.lists.flatMap { $0.items.compactMap(\.photo) })
            if recoveryFiles.isEmpty, let keys = try? await photos.list() {
                for key in keys where !referenced.contains(key) { try? await photos.remove(key) }
            }
            loaded = true; loadFailed = false; storageFull = false
        }
        catch {
            rawDataURL = await repository.existingDataURL()
            recoveryFiles = (try? await repository.recoveryFiles()) ?? []
            storageFull = Self.isStorageFull(error)
            loadFailed = true
        }
    }
    private static func isStorageFull(_ error: Error) -> Bool {
        let ns = error as NSError
        if ns.domain == NSCocoaErrorDomain && ns.code == NSFileWriteOutOfSpaceError { return true }
        if ns.domain == NSPOSIXErrorDomain && ns.code == 28 { return true }
        if let underlying = ns.userInfo[NSUnderlyingErrorKey] as? NSError { return isStorageFull(underlying) }
        return false
    }
    private func scheduleSave() {
        pendingSave?.cancel()
        pendingSave = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(200)) } catch { return }
            await self?.flushSave()
        }
    }
    func stage(_ candidate: AppData) {
        guard !mutationBusy else { return }
        data = candidate
        scheduleSave()
    }
    func clearMutationFailure() { mutationFailed = false }
    /// Candidate transactions cannot race with other candidate transactions.
    /// While suspended, flushSave and ordinary setters do not overwrite it.
    func commit(_ candidate: AppData) async -> Bool {
        guard loaded, !mutationBusy else { return false }
        mutationBusy = true
        pendingSave?.cancel()
        pendingSave = nil
        defer { mutationBusy = false }
        do {
            try await repository.save(candidate)
            data = candidate
            rawDataURL = repository.dataURL
            storageFull = false
            saveFailed = false
            mutationFailed = false
            return true
        } catch {
            storageFull = Self.isStorageFull(error)
            mutationFailed = true
            return false
        }
    }
    @discardableResult
    func flushSave() async -> Bool {
        guard loaded, !mutationBusy else { return false }
        pendingSave?.cancel()
        pendingSave = nil
        do { try await repository.save(data); rawDataURL = repository.dataURL; storageFull = false; saveFailed = false; return true }
        catch { storageFull = Self.isStorageFull(error); saveFailed = true; return false }
    }
}
