import SwiftUI

struct HomeView:View {
    let store:AppStore
    let onNew:()->Void
    let onTemplates:()->Void
    let onSurprise:()->Void
    let onOpen:(RankList)->Void
    let onRerank:(ID)->Void
    let onEdit:(ID)->Void
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicType
    @State private var deleteTarget:RankList?
    @State private var confirmDelete=false
    @State private var query = ""
    @State private var filter = LibraryFilter.all
    @State private var category: CategoryId?
    @State private var sort = LibrarySort.recent
    private var lists: [RankList] { store.library(query: query, filter: filter, category: category, sort: sort) }
    var body:some View {
        ScrollView {
            VStack(spacing:Spacing.sp5) {
                RecoveryBanner(store: store)
                HStack(spacing: Spacing.sp2) {
                    Image(systemName: "magnifyingglass").foregroundStyle(Palette.ink2).accessibilityHidden(true)
                    TextField("Search", text: $query).rankFont(.body).accessibilityIdentifier("librarySearch")
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    if !query.isEmpty {
                        Button { query = "" } label: {
                            Image(systemName: "xmark.circle.fill").frame(width: 44, height: 44)
                        }.accessibilityLabel("Clear search")
                    }
                }.padding(.horizontal, Spacing.sp3).frame(minHeight: 44)
                    .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.sm))
                filters
                if lists.isEmpty {
                    if store.data.lists.isEmpty && query.isEmpty && filter == .all && category == nil { empty }
                    else {
                        RankEmptyState(title: "Nothing found", message: "Try a different search.", actionTitle: "Clear search") {
                            query = ""; filter = .all; category = nil
                        }
                    }
                } else {
                    LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:Spacing.sp3,alignment:.top),count:dynamicType.isAccessibilitySize ? 1 : 2),spacing:Spacing.sp3) {
                        ForEach(lists) { list in listCard(list) }
                    }
                }
            }
            .padding(Spacing.sp4).frame(maxWidth:520)
            .frame(maxWidth:.infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(ArenaBackground())
        .coachMarks(store, tips: [.homeCreate])
        .navigationTitle("My lists")

        .toolbar {
            ToolbarItem(placement:.topBarTrailing) {
                Menu {
                    Button("New list", systemImage: "plus", action: onNew).accessibilityIdentifier("newList")
                    Button("From template", systemImage: "list.bullet.rectangle", action: onTemplates)
                    Button("Surprise me", systemImage: "shuffle", action: onSurprise)
                } label: {
                    Label("New list",systemImage:"plus").labelStyle(.iconOnly).frame(minWidth:44,minHeight:44)
                }.accessibilityIdentifier("newListMenu")
            }
        }
        .safeAreaInset(edge: .bottom) {
            if store.pendingDeletion != nil {
                HStack {
                    Text("List deleted").rankFont(.small)
                    Spacer()
                    Button("Undo") { Task { _ = await store.restoreDeletion() } }.frame(minHeight: 44)
                }.padding(Spacing.sp3).foregroundStyle(Palette.surface)
                    .background(Palette.ink, in: RoundedRectangle(cornerRadius: Radius.md))
                    .padding(.horizontal, Spacing.sp4)
            }
        }
        .confirmationDialog("Delete list?",isPresented:$confirmDelete,titleVisibility:.visible) {
            Button("Delete",role:.destructive) {
                if let deleteTarget {
                    Task { _=await store.deleteForUndo(deleteTarget.id);self.deleteTarget=nil }
                }
            }
            Button("Cancel",role:.cancel) { deleteTarget=nil }
        } message: {
            if let deleteTarget {
                Text(verbatim: String(format: RankCopy.localized("library.deleteConfirm", locale: locale), locale: locale, deleteTarget.title))
            }
        }
    }
    private var filters: some View {
        VStack(spacing: Spacing.sp2) {
            ScrollView(.horizontal) {
                HStack(spacing: Spacing.sp2) {
                    ForEach(LibraryFilter.allCases, id: \.self) { choice in
                        Button { filter = choice } label: {
                            Text(choice.title).rankFont(.small).padding(.horizontal, Spacing.sp3)
                                .frame(minHeight: 44)
                                .background(filter == choice ? Palette.surface2 : Palette.surface, in: Capsule())
                                .overlay(Capsule().strokeBorder(filter == choice ? Palette.red : Palette.line))
                        }.buttonStyle(.plain).accessibilityAddTraits(filter == choice ? .isSelected : [])
                    }
                }
            }.scrollIndicators(.hidden)
            HStack {
                Menu {
                    Button("All categories") { category = nil }
                    ForEach(CategoryId.allCases, id: \.self) { value in
                        Button { category = value } label: {
                            if category == value { Label(value.title, systemImage: "checkmark") } else { Text(value.title) }
                        }
                    }
                } label: {
                    Label(category?.title ?? "All categories", systemImage: "line.3.horizontal.decrease.circle").rankFont(.small).frame(minHeight: 44)
                }
                Spacer()
                Menu {
                    ForEach(LibrarySort.allCases, id: \.self) { value in
                        Button { sort = value } label: {
                            if sort == value { Label(value.title, systemImage: "checkmark") } else { Text(value.title) }
                        }
                    }
                } label: {
                    Label(sort.title, systemImage: "arrow.up.arrow.down").rankFont(.small).frame(minHeight: 44)
                }
            }
        }.foregroundStyle(Palette.ink)
    }
    private var empty:some View {
        VStack(spacing:Spacing.sp5) {
            HStack(alignment:.bottom,spacing:Spacing.sp2) {
                RoundedRectangle(cornerRadius:Radius.sm).fill(Palette.blue).frame(width:Spacing.sp7,height:Spacing.sp8)
                VStack(spacing:Spacing.sp1) {
                    Image(systemName:"crown.fill").font(.system(size:Spacing.sp6)).foregroundStyle(Palette.gold)
                    RoundedRectangle(cornerRadius:Radius.sm).fill(Palette.gold).frame(width:Spacing.sp7,height:Spacing.sp8+Spacing.sp4)
                }
                RoundedRectangle(cornerRadius:Radius.sm).fill(Palette.red).frame(width:Spacing.sp7,height:Spacing.sp7)
            }
            .accessibilityHidden(true)
            Text("No lists yet").rankFont(.h1)
            Text("Start with a ready-made list or build your own.").rankFont(.body).foregroundStyle(Palette.ink2)
            Button("Browse templates", action: onTemplates).buttonStyle(RankButtonStyle()).accessibilityIdentifier("browseTemplates")
            Button("New list",action:onNew).buttonStyle(RankButtonStyle(kind: .secondary)).accessibilityIdentifier("emptyNewList")
        }
        .multilineTextAlignment(.center)
        .padding(.vertical,Spacing.sp4)
        .foregroundStyle(Palette.ink)
    }
    private func listCard(_ list:RankList)->some View {
        RankCard {
            VStack(alignment:.leading,spacing:Spacing.sp2) {
                HStack {
                    Text(verbatim:list.emoji.isEmpty ? list.category.emoji : list.emoji)
                        .font(.system(size:Spacing.sp6)).accessibilityHidden(true)
                    Spacer(minLength:0)
                    if list.pinned { Image(systemName: "pin.fill").foregroundStyle(Palette.redText).accessibilityLabel("Pinned") }
                    Menu {
                        Button(list.pinned ? "Unpin" : "Pin", systemImage: list.pinned ? "pin.slash" : "pin") {
                            Task { _ = await store.togglePin(list.id) }
                        }
                        if list.status != .archived {
                            Button("Edit list", systemImage: "pencil") { onEdit(list.id) }
                        }
                        Button("Duplicate", systemImage: "plus.square.on.square") { duplicate(list, rerank: false) }
                        Button("Re-rank", systemImage: "arrow.clockwise") { duplicate(list, rerank: true) }
                            .disabled(list.items.count < 2)
                        Button(list.status == .archived ? "Restore" : "Archive", systemImage: list.status == .archived ? "tray.and.arrow.up" : "archivebox") {
                            Task { _ = await store.archiveList(list.id, archived: list.status != .archived) }
                        }
                        Button("Delete",systemImage:"trash",role:.destructive) { deleteTarget=list;confirmDelete=true }
                    } label: {
                        Image(systemName:"ellipsis.circle").font(.system(size:24)).frame(width:44,height:44)
                    }.accessibilityLabel("List actions")
                }
                Button {
                    if list.status == .archived {
                        Task { if await store.archiveList(list.id, archived: false), let restored = store.list(list.id) { onOpen(restored) } }
                    } else { onOpen(list) }
                } label: {
                    VStack(alignment:.leading,spacing:Spacing.sp3) {
                        Text(verbatim:list.title).rankFont(.h2).foregroundStyle(Palette.ink)
                            .fixedSize(horizontal:false,vertical:true)
                            .frame(maxWidth:.infinity,alignment:.leading)
                        Text(verbatim:RankCopy.itemCount(list.activeItems.count,locale:locale)).rankFont(.small).foregroundStyle(Palette.ink2)
                        status(list)
                        if list.status == .archived { Text("Restore").rankFont(.small).foregroundStyle(Palette.redText) }
                    }.frame(maxWidth:.infinity,minHeight:44,alignment:.leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children:.combine)
                .accessibilityIdentifier("listCard-"+list.id)
            }
        }
        .overlay(alignment:.top) {
            RoundedRectangle(cornerRadius:Radius.sm).fill(list.accent.color)
                .frame(height:Spacing.sp1)
                .padding(.horizontal,Spacing.sp3)
                .allowsHitTesting(false)
        }
    }
    private func duplicate(_ list: RankList, rerank: Bool) {
        let format = RankCopy.localized("library.copyTitle", locale: locale)
        let suffixLength = String(format: format, locale: locale, "").count
        let title = String(format: format, locale: locale, String(list.title.prefix(max(0, 60 - suffixLength))))
        Task {
            if let id = await store.duplicateList(list.id, title: title) {
                if rerank { onRerank(id) }
                else if let copy = store.list(id) { onOpen(copy) }
            }
        }
    }
    @ViewBuilder private func status(_ list:RankList)->some View {
        switch list.status {
        case .draft:
            Text("Draft").rankFont(.micro).foregroundStyle(Palette.ink2)
        case .ranking:
            VStack(alignment:.leading,spacing:Spacing.sp2) {
                Text("In progress").rankFont(.micro).foregroundStyle(Palette.ink2)
                RankProgress(completed:list.currentPhaseDuels.count,total:store.estimatedPhaseDuels(list))
            }
        case .done:
            HStack(alignment:.top,spacing:Spacing.sp1) {
                Image(systemName:"crown.fill").foregroundStyle(Palette.gold).accessibilityLabel("Alpha")
                Text(verbatim:list.visibleOrder.first.flatMap { id in list.items.first { $0.id==id }?.name } ?? "")
                    .rankFont(.small).foregroundStyle(Palette.ink)
                    .fixedSize(horizontal:false,vertical:true)
            }
        case .archived: Text("Archived").rankFont(.micro).foregroundStyle(Palette.ink2)
        }
    }
}

private extension LibraryFilter {
    var title: LocalizedStringKey {
        switch self {
        case .all: "All"
        case .progress: "In progress"
        case .done: "Done"
        case .drafts: "Drafts"
        case .archived: "Archived"
        }
    }
}
private extension LibrarySort {
    var title: LocalizedStringKey {
        switch self {
        case .recent: "Recent"
        case .alphabetic: "A–Z"
        case .itemCount: "Item count"
        }
    }
}
