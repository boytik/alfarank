import SwiftUI

@main
struct AlphaRankApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store = AppStore()
    @State private var selection = 0
    @State private var path: [Route] = []
    var body: some Scene {
        WindowGroup {
            @Bindable var store = store
            if store.loaded { TabView(selection: $selection) {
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
                            TextField("Name", text: $store.name).textFieldStyle(.roundedBorder)
                                .frame(minHeight: 44)
                        }.padding(Spacing.sp4).frame(maxWidth: 520)
                    }.background(ArenaBackground()).navigationTitle("Profile")
                }.tabItem { Label("Profile", systemImage: "person.crop.circle") }.tag(1)
                NavigationStack {
                    ScrollView {
                        VStack(alignment: .leading, spacing: Spacing.sp4) {
                            Text("Theme").rankFont(.h2)
                            Picker("Theme", selection: $store.theme) {
                                ForEach(Theme.allCases, id: \.self) { Text($0.title).tag($0) }
                            }.pickerStyle(.inline)
                            Picker("Language", selection: $store.language) {
                                Text("English").tag(Language.en)
                                Text("Russian").tag(Language.ru)
                            }.pickerStyle(.inline)
                        }.padding(Spacing.sp4).frame(maxWidth: 520)
                    }.background(ArenaBackground()).navigationTitle("Settings")
                }.tabItem { Label("Settings", systemImage: "gearshape") }.tag(2)
            }
            .environment(\.locale, Locale(identifier: store.language.rawValue))
            .tint(Palette.redText)
            .preferredColorScheme(store.theme.colorScheme)
            .onChange(of: scenePhase) { _, phase in if phase != .active { Task { await store.flushSave() } } }
            .alert("Unable to save data", isPresented: Binding(get: { store.saveFailed }, set: { _ in })) {
                Button("Retry") { Task { await store.flushSave() } }
            }
            .onOpenURL { url in
                if let route = Route(url: url) { selection = 0; path = [route] }
            }
            } else if store.loadFailed {
                RecoveryView(title: "Unable to load data") { Task { await store.load() } }
            }
            else {
                ProgressView().task {
                    await store.load()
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
                        RankCard { HStack {
                            Text(route.title).rankFont(.h3)
                            Spacer()
                            Image(systemName: "chevron.right").accessibilityHidden(true)
                        }.frame(minHeight: 44) }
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
