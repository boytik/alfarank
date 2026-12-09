import SwiftUI

@main
struct AlphaRankApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store = AppStore()
    @FocusState private var nameFocused: Bool
    @State private var selection = 0
    @State private var path: [Route] = []
    @State private var noticeIDs:[ID]=[]
    @State private var noticeListID:ID?
    @State private var noticeRematchOrigin: Int?
    @State private var shareSelection: ShareSelection?
    var body: some Scene {
        WindowGroup {
            @Bindable var store = store
            if store.loaded && !store.data.onboarding.done {
                OnboardingView(store: store) { route in
                    selection = 0; path = route.map { [$0] } ?? []
                }
                .environment(\.locale, Locale(identifier: store.language.rawValue))
                .tint(Palette.redText).preferredColorScheme(store.theme.colorScheme)
                .alert("Unable to save data", isPresented: Binding(get: { store.mutationFailed }, set: { if !$0 { store.clearMutationFailure() } })) {
                    Button("OK") { store.clearMutationFailure() }
                } message: {
                    if store.storageFull { Text("Storage is full — export a backup and remove some photos") }
                }
                .onOpenURL { url in
                    if let route = Route(url: url) { Task { if await store.completeOnboarding() { selection = 0; path = [route] } } }
                }
            } else if store.loaded { TabView(selection: $selection) {
                NavigationStack(path: $path) {
                    HomeView(store:store,onNew:{ path.append(.newList) },onTemplates: { path.append(.templates) }, onSurprise: {
                        Task { if let template = rankTemplates.randomElement(), let id = await store.createTemplateDraft(template) { path.append(.edit(id)) } }
                    },onOpen:{ list in
                        switch list.status {
                        case .draft: path.append(.edit(list.id))
                        case .ranking: path.append(.start(list.id))
                        case .done: path.append(.ranking(list.id))
                        case .archived: break
                        }
                    }, onRerank: { path.append(.start($0)) }, onEdit: { path.append(.edit($0)) })
                        .navigationDestination(for: Route.self) { route in
                            switch route {
                            case .newList:
                                NewListEntryView(store:store,onStart:{ path.append(.start($0)) },onBack:{ if !path.isEmpty { path.removeLast() } })
                            case .edit(let id):
                                if let list=store.list(id),list.status == .draft {
                                    ListEditorView(store:store,list:list,onStart:{ path.append(.start($0)) },onBack:{ if !path.isEmpty { path.removeLast() } })
                                } else if let list = store.list(id), list.status == .done || list.status == .ranking {
                                    RankedListEditorView(store: store, list: list, onSaved: {
                                        if store.list(id)?.status == .draft { path = [.edit(id)] }
                                        else if !path.isEmpty { path.removeLast() }
                                    })
                                } else { StateRecoveryView(store: store) { path = [] } }
                            case .templates:
                                TemplatesView(store:store,onUse:{ path.append(.edit($0)) })
                            case .start(let id):
                                PreDuelView(store:store,id:id,onDuel:{ path.append(.duel(id)) }, onEdit: { path.append(.edit(id)) }, onRestart: { path = [] })
                            case .duel(let id):
                                DuelView(store:store,id:id,onPause:{ path=[] },onFinished:{ inserted, origin in
                                    if let list = store.list(id), list.status == .done {
                                        noticeIDs = inserted; noticeListID = id; noticeRematchOrigin = origin
                                        Task {
                                            if inserted.isEmpty, list.goal == .full, !list.revealSeen, await store.markRevealSeen(id) {
                                                path = [.reveal(id)]
                                            } else { path = [.ranking(id)] }
                                        }
                                    }
                                })
                            case .reveal(let id):
                                RevealView(store: store, id: id, onRanking: { path = [.ranking(id)] }, onShare: { path = [.ranking(id)]; shareSelection = ShareSelection(id: id) })
                            case .ranking(let id):
                                RankingView(store:store,id:id,noticeIDs:noticeListID==id ? noticeIDs:[], rematchOrigin: noticeListID == id ? noticeRematchOrigin : nil,
                                    onDismissNotice:{ noticeIDs=[];noticeListID=nil;noticeRematchOrigin=nil },
                                    onStartInsertion:{ path=[.duel(id)] }, onEdit: { path.append(.edit(id)) }, onRestart: { path = [] }, onReplay: { path = [.reveal(id)] }, onShare: { shareSelection = ShareSelection(id: id) }, onStats: { path.append(.stats(id)) },
                                    onRerank: { path = [.start($0)] }, onDuplicate: { path = [.edit($0)] })
                            case .stats(let id): StatsView(store: store, id: id, onRestart: { path = [] })
                            case .share(let id): ShareRankingView(store: store, id: id)
                            default: page(route.title,routes:route.next)
                            }
                        }
                }
                .tabItem { Label("My lists", systemImage: "list.bullet.rectangle") }.tag(0)
                NavigationStack {
                    ScrollView {
                        VStack(alignment: .leading, spacing: Spacing.sp4) {
                            Text("Profile").rankFont(.h1)
                            if !store.data.lists.contains(where: { $0.status == .done }) {
                                RankCard { Text("Finish your first ranking to see stats").rankFont(.body).foregroundStyle(Palette.ink2) }
                            }
                            TextField("Name", text: $store.name).textFieldStyle(.roundedBorder)
                                .focused($nameFocused).submitLabel(.done).onSubmit { nameFocused = false }
                                .frame(minHeight: 44)
                        }.padding(Spacing.sp4).frame(maxWidth: 520)
                    }.background(ArenaBackground()).navigationTitle("Profile")
                }.tabItem { Label("Profile", systemImage: "person.crop.circle") }.tag(1)
                NavigationStack {
                    ScrollView {
                        VStack(alignment: .leading, spacing: Spacing.sp4) {
                            RecoveryBanner(store: store)
                            ForEach(store.recoveryFiles, id: \.self) { url in
                                ShareLink(item: url) {
                                    VStack(alignment: .leading) {
                                        Label("Export recovered data", systemImage: "square.and.arrow.up")
                                        Text(verbatim: url.lastPathComponent).rankFont(.micro)
                                    }
                                }.buttonStyle(RankButtonStyle(kind: .secondary))
                            }
                            Text("Theme").rankFont(.h2)
                            RankCard {
                                VStack(spacing: Spacing.sp2) {
                                    ForEach(Theme.allCases, id: \.self) { theme in
                                        choice(theme.title, selected: store.theme == theme) { store.theme = theme }
                                    }
                                }
                            }
                            if store.storageFull, let url = store.rawDataURL {
                                ShareLink(item: url) { Label("Export data", systemImage: "square.and.arrow.up") }
                                    .buttonStyle(RankButtonStyle(kind: .secondary))
                            }
                            Text("Feedback").rankFont(.h2)
                            RankCard {
                                VStack(spacing: Spacing.sp2) {
                                    Toggle("Sound", isOn: $store.sound).frame(minHeight: 44)
                                    Toggle("Haptics", isOn: $store.haptics).frame(minHeight: 44)
                                }
                            }
                            Button("Reset tips") { Task { _ = await store.resetTips() } }.buttonStyle(RankButtonStyle(kind: .secondary))
                            Button("Repeat onboarding") { Task { _ = await store.repeatOnboarding() } }.buttonStyle(RankButtonStyle(kind: .secondary))
                            Text("Language").rankFont(.h2)
                            RankCard {
                                VStack(spacing: Spacing.sp2) {
                                    choice("English", selected: store.language == .en) { store.language = .en }
                                    choice("Russian", selected: store.language == .ru) { store.language = .ru }
                                }
                            }
                        }.padding(Spacing.sp4).frame(maxWidth: 520)
                    }.background(ArenaBackground()).navigationTitle("Settings")
                }.tabItem { Label("Settings", systemImage: "gearshape") }.tag(2)
            }
            .sheet(item: $shareSelection) { selection in ShareRankingView(store: store, id: selection.id) }
            .environment(\.locale, Locale(identifier: store.language.rawValue))
            .tint(Palette.redText)
            .preferredColorScheme(store.theme.colorScheme)
            .onChange(of: scenePhase) { _, phase in if phase != .active { Task { await store.flushSave() } } }
            .alert("Unable to save data", isPresented: Binding(get: { store.saveFailed || store.mutationFailed }, set: { if !$0 { store.clearMutationFailure() } })) {
                if store.mutationFailed { Button("OK") { store.clearMutationFailure() } }
                else { Button("Retry") { Task { await store.flushSave() } } }
            } message: {
                if store.storageFull { Text("Storage is full — export a backup and remove some photos") }
                else if store.mutationFailed { Text("Your change was not saved. Please try again.") }
            }
            .onOpenURL { url in
                if let route = Route(url: url) { selection = 0; path = [route] }
            }
            } else if store.loadFailed {
                StateRecoveryView(store: store) { Task { await store.load() } }
            }
            else {
                ProgressView().task {
                    await store.load()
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
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.ink)
        .accessibilityAddTraits(selected ? .isSelected : [])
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
private struct ShareSelection: Identifiable { let id: ID }
