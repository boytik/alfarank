import Foundation
import Observation

@MainActor @Observable
final class AppStore {
    private(set) var data = AppData()
    private(set) var loaded = false
    private(set) var loadFailed = false
    private(set) var saveFailed = false
    @ObservationIgnored private let repository: DataRepository
    @ObservationIgnored private var pendingSave: Task<Void, Never>?
    init(repository: DataRepository = DataRepository()) { self.repository = repository }
    var theme: Theme {
        get { data.settings.theme }
        set { data.settings.theme = newValue; scheduleSave() }
    }
    var language: Language {
        get { data.settings.language }
        set { data.settings.language = newValue; scheduleSave() }
    }
    var name: String {
        get { data.profile.name ?? "" }
        set { data.profile.name = newValue.isEmpty ? nil : newValue; scheduleSave() }
    }
    func load() async {
        guard !loaded else { return }
        do { data = try await repository.load(); loaded = true; loadFailed = false }
        catch { loadFailed = true }
    }
    private func scheduleSave() {
        pendingSave?.cancel()
        pendingSave = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(200)) } catch { return }
            await self?.flushSave()
        }
    }
    func flushSave() async {
        guard loaded else { return }
        pendingSave?.cancel()
        pendingSave = nil
        do { try await repository.save(data); saveFailed = false }
        catch { saveFailed = true }
    }
}
