import SwiftUI

@main
struct AlphaRankApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var data = AppData()
    @State private var loaded = false
    @State private var failed = false
    private let repository = DataRepository()
    private var theme: Binding<Theme> { $data.settings.theme }
    private var name: Binding<String> {
        Binding(get: { data.profile.name ?? "" }, set: { data.profile.name = $0.isEmpty ? nil : $0 })
    }
    private func flushSave() async {
        guard loaded else { return }
        do { try await repository.save(data) } catch { failed = true }
    }
    @State private var selection = 0
    @State private var path: [Route] = []
    var body: some Scene {
        WindowGroup {
            if loaded { TabView(selection: $selection) {
                NavigationStack(path: $path) {
                    page("My lists", routes: [.newList, .templates, .ranking("preview"), .champions, .onboarding, .challenge("preview"), .result("preview")])
                        .navigationDestination(for: Route.self) { route in
                            if case .share = route { SharePreview() }
                            else { page(route.title, routes: route.next) }
                        }
                }
                .tabItem { Label("My lists", systemImage: "list.bullet.rectangle") }.tag(0)
                NavigationStack {
                    ScrollView {
                        VStack(alignment: .leading, spacing: Spacing.sp4) {
                            Text("Profile").rankFont(.h1)
                            TextField("Name", text: name).textFieldStyle(.roundedBorder)
                                .frame(minHeight: 44)
                        }.padding(Spacing.sp4).frame(maxWidth: 520)
                    }.background(ArenaBackground()).navigationTitle("Profile")
                }.tabItem { Label("Profile", systemImage: "person.crop.circle") }.tag(1)
                NavigationStack {
                    ScrollView {
                        VStack(alignment: .leading, spacing: Spacing.sp4) {
                            Text("Theme").rankFont(.h2)
                            Picker("Theme", selection: theme) {
                                ForEach(Theme.allCases, id: \.self) { Text($0.title).tag($0) }
                            }.pickerStyle(.inline)
                        }.padding(Spacing.sp4).frame(maxWidth: 520)
                    }.background(ArenaBackground()).navigationTitle("Settings")
                }.tabItem { Label("Settings", systemImage: "gearshape") }.tag(2)
            }
            .tint(Palette.redText)
            .preferredColorScheme(data.settings.theme.colorScheme)
            .onChange(of: data) { _, _ in Task { await flushSave() } }
            .onChange(of: scenePhase) { _, phase in if phase != .active { Task { await flushSave() } } }
            .onOpenURL { url in
                if let route = Route(url: url) { selection = 0; path = [route] }
            }
            } else if failed { Text("Unable to load data") }
            else {
                ProgressView().task {
                    do { data = try await repository.load(); loaded = true } catch { failed = true }
                }
            }
        }
    }
    private func page(_ title: LocalizedStringKey, routes: [Route]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.sp4) {
                Text(title).rankFont(.h1)
                Text("Screen preview").rankFont(.small).foregroundStyle(Palette.ink2)
                ForEach(routes, id: \.self) { route in
                    NavigationLink(value: route) {
                        HStack {
                            Text(route.title).rankFont(.h3)
                            Spacer()
                            Image(systemName: "chevron.right").accessibilityHidden(true)
                        }.padding(Spacing.sp4).frame(minHeight: 44)
                            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md))
                    }
                    .foregroundStyle(Palette.ink)
                }
            }.padding(Spacing.sp4).frame(maxWidth: 520)
        }.background(ArenaBackground()).navigationTitle(title).navigationBarTitleDisplayMode(.inline)
    }
}
private struct SharePreview: View {
    var body: some View {
        Text("Share").rankFont(.h1).frame(maxWidth: .infinity, maxHeight: .infinity).background(ArenaBackground())
    }
}
