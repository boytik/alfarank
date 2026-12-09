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
    var pendingDeletion: RankList?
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
    var photos: PhotoStore { repository.photos }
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
            // Existing libraries predate onboarding; do not interrupt their users.
            if !data.onboarding.done && !data.lists.isEmpty {
                data.onboarding = OnboardingState(step: 5, done: true)
                try await repository.save(data)
            }
            loaded = true; loadFailed = false
            let referenced = Set(data.lists.flatMap { $0.items.compactMap(\.photo) })
            if let keys = try? await photos.list() {
                for key in keys where !referenced.contains(key) { try? await photos.remove(key) }
            }
        }
        catch { loadFailed = true }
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
            saveFailed = false
            mutationFailed = false
            return true
        } catch {
            mutationFailed = true
            return false
        }
    }
    @discardableResult
    func flushSave() async -> Bool {
        guard loaded, !mutationBusy else { return false }
        pendingSave?.cancel()
        pendingSave = nil
        do { try await repository.save(data); saveFailed = false; return true }
        catch { saveFailed = true; return false }
    }
}
