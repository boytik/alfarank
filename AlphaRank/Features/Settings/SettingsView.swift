import SwiftUI
import UniformTypeIdentifiers

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents else { throw RepositoryError.invalidSchema }
        data = bytes
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct SettingsView: View {
    let store: AppStore
    let onReplace: () -> Void
    @Environment(\.locale) private var locale
    @State private var includePhotos = true
    @State private var document: BackupDocument?
    @State private var exportFile = false
    @State private var importFile = false
    @State private var backup: BackupEnvelope?
    @State private var confirmImport = false
    @State private var invalidBackup = false
    @State private var confirmDelete = false
    @State private var confirmation = ""
    @State private var privacy = false
    @State private var busy = false
    @State private var bytes: Int64 = 0

    var body: some View {
        @Bindable var store = store
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.sp4) {
                RecoveryBanner(store: store)
                ForEach(store.recoveryFiles, id: \.self) { url in
                    ShareLink(item: url) { Label("Export recovered data", systemImage: "square.and.arrow.up") }
                        .buttonStyle(RankButtonStyle(kind: .secondary))
                }
                Text("Appearance").rankFont(.h2)
                RankCard {
                    VStack(spacing: Spacing.sp2) {
                        ForEach(Theme.allCases, id: \.self) { theme in
                            choice(theme.title, selected: store.theme == theme) { store.theme = theme }
                        }
                        Divider()
                        Picker("Accent", selection: $store.accent) {
                            ForEach(AccentId.allCases, id: \.self) { accent in
                                Label { Text(accent.title) } icon: { Circle().fill(accent.color).frame(width: 20, height: 20) }.tag(accent)
                            }
                        }.frame(minHeight: 44)
                    }
                }
                Text("Feedback").rankFont(.h2)
                RankCard {
                    VStack(spacing: Spacing.sp3) {
                        Toggle("Sound", isOn: $store.sound).frame(minHeight: 44)
                        Toggle("Haptics", isOn: $store.haptics).frame(minHeight: 44)
                        Picker("Blitz timer", selection: $store.blitzSeconds) {
                            ForEach([2,3,5], id: \.self) { value in Text(verbatim: "\(value) s").tag(value) }
                        }.frame(minHeight: 44)
                    }
                }
                Text("Language").rankFont(.h2)
                RankCard {
                    VStack {
                        choice("English", selected: store.language == .en) { store.language = .en }
                        choice("Russian", selected: store.language == .ru) { store.language = .ru }
                    }
                }
                Text("You").rankFont(.h2)
                RankCard {
                    VStack(alignment: .leading, spacing: Spacing.sp2) {
                        TextField("Name", text: $store.name).textFieldStyle(.roundedBorder).frame(minHeight: 44)
                            .onChange(of: store.name) { _, value in if value.count > 24 { store.name = String(value.prefix(24)) } }
                        Text("Preferred categories").rankFont(.h3)
                        ForEach(CategoryId.allCases, id: \.self) { category in
                            choice(category.title, selected: store.data.profile.preferredCategories.contains(category)) { store.togglePreferredCategory(category) }
                        }
                    }
                }
                Text("Tips").rankFont(.h2)
                Button("Repeat onboarding") { Task { _ = await store.repeatOnboarding() } }.buttonStyle(RankButtonStyle(kind: .secondary))
                Button("Reset tips") { Task { _ = await store.resetTips() } }.buttonStyle(RankButtonStyle(kind: .secondary))
                Text("Data").rankFont(.h2)
                RankCard {
                    VStack(alignment: .leading, spacing: Spacing.sp3) {
                        Toggle("Include photos", isOn: $includePhotos).frame(minHeight: 44)
                        Button("Export backup") { export() }.buttonStyle(RankButtonStyle()).accessibilityIdentifier("exportBackup")
                        Button("Import backup") { importFile = true }.buttonStyle(RankButtonStyle(kind: .secondary)).accessibilityIdentifier("importBackup")
                        HStack {
                            Text("Storage used").rankFont(.small)
                            Spacer()
                            Text(verbatim: ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)).rankFont(.small)
                        }
                    }
                }
                Text("Danger zone").rankFont(.h2)
                Button("Delete all data", role: .destructive) { confirmation = ""; confirmDelete = true }
                    .buttonStyle(RankButtonStyle(kind: .ghost)).accessibilityIdentifier("deleteAllData")
                Text("About").rankFont(.h2)
                RankCard {
                    VStack(alignment: .leading, spacing: Spacing.sp3) {
                        Text("Alpha Rank").rankFont(.h3)
                        Text(verbatim: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0").rankFont(.small)
                        Button("Privacy policy") { privacy = true }.frame(minHeight: 44)
                        Text("Made with Alpha Rank").rankFont(.small).foregroundStyle(Palette.ink2)
                    }
                }
            }.padding(Spacing.sp4).frame(maxWidth: 520).frame(maxWidth: .infinity)
        }.background(ArenaBackground()).navigationTitle("Settings")
            .disabled(busy)
            .task { bytes = await store.storageBytes() }
            .fileExporter(isPresented: $exportFile, document: document, contentType: .json,
                          defaultFilename: "alpha-rank-backup-" + Date().formatted(.iso8601.year().month().day())) { result in
                if case .failure = result { invalidBackup = true }
                document = nil
            }
            .fileImporter(isPresented: $importFile, allowedContentTypes: [.json]) { result in
                if case .success(let url) = result {
                    busy = true
                    Task {
                        do { backup = try await store.readBackup(url); confirmImport = true }
                        catch { invalidBackup = true }
                        busy = false
                    }
                }
            }
            .confirmationDialog("Replace all data?", isPresented: $confirmImport, titleVisibility: .visible) {
                Button("Replace all data", role: .destructive) {
                    guard let backup else { return }
                    busy = true
                    Task {
                        if await store.restoreBackup(backup) { onReplace() }
                        busy = false
                    }
                }
                Button("Cancel", role: .cancel) { backup = nil }
            } message: {
                if let backup { Text(verbatim: backupSummary(backup)) }
            }
            .alert("Couldn't read this backup", isPresented: $invalidBackup) { Button("OK", role: .cancel) {} }
            .alert("Delete all data?", isPresented: $confirmDelete) {
                TextField("Type DELETE", text: $confirmation).textInputAutocapitalization(.characters)
                Button("Delete all data", role: .destructive) {
                    busy = true
                    Task {
                        if await store.deleteAllData(confirmation: confirmation) { onReplace() }
                        busy = false
                    }
                }.disabled(confirmation != "DELETE")
                Button("Cancel", role: .cancel) {}
            } message: { Text("Type DELETE to permanently remove all lists, photos and settings.") }
            .sheet(isPresented: $privacy) {
                RankSheet {
                    VStack(alignment: .leading, spacing: Spacing.sp4) {
                        Text("Privacy policy").rankFont(.h1)
                        Text("Alpha Rank stores lists, duels, profile, settings and photos only on your device. No data is collected or transmitted to us.").rankFont(.body)
                        Text("Data is shared only when you explicitly export or share it. You can remove all data in Settings or by deleting the app.").rankFont(.body)
                        Button("Done") { privacy = false }.buttonStyle(RankButtonStyle(kind: .secondary))
                    }
                }
            }
    }

    private func choice(_ title: LocalizedStringKey, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).rankFont(.body)
                Spacer()
                if selected { Image(systemName: "checkmark").accessibilityHidden(true) }
            }.frame(minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(.plain).foregroundStyle(Palette.ink).accessibilityAddTraits(selected ? .isSelected : [])
    }
    private func export() {
        busy = true
        Task {
            do { document = BackupDocument(data: try await store.exportBackup(includePhotos: includePhotos)); exportFile = true }
            catch { invalidBackup = true }
            busy = false
        }
    }
    private func backupSummary(_ backup: BackupEnvelope) -> String {
        let date = Date(timeIntervalSince1970: Double(backup.exportedAt) / 1000).formatted(.dateTime.day().month().year().locale(locale))
        let duels = backup.lists.reduce(0) { $0 + $1.duels.count }
        return String(format: RankCopy.localized("backup.summary", locale: locale), locale: locale, date, backup.lists.count, duels)
    }
}
