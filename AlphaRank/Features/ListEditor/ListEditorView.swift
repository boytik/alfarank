import SwiftUI
import PhotosUI

struct NewListEntryView: View {
    let store: AppStore
    let onStart: (ID) -> Void
    let onBack: () -> Void
    @Environment(\.locale) private var locale
    @State private var id: ID?
    var body: some View {
        Group {
            if let id, let list = store.list(id) {
                ListEditorView(store:store,list:list,isNew:true,onStart:onStart,onBack:onBack)
            } else if store.mutationFailed {
                RecoveryView(title:"Unable to save data") { Task { await create() } }
            } else { ArenaBackground().task { await create() } }
        }
        .navigationTitle("New list")
    }
    private func create() async {
        guard id == nil else { return }
        id = await store.createDraft(untitled:RankCopy.localized("Untitled list",locale:locale))
    }
}

struct ListEditorView: View {
    let store: AppStore
    let id: ID
    let isNew: Bool
    let onStart: (ID) -> Void
    let onBack: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicType
    @FocusState private var focus: String?
    @State private var form: DraftEdit
    @State private var deleteID: ID?
    @State private var showDelete = false
    @State private var moving = false
    @State private var busy = false
    @State private var pasteSheet = false
    @State private var photoTarget: ID?
    @State private var photoPicker = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var photoError = false
    init(store: AppStore, list: RankList, isNew: Bool = false, onStart: @escaping (ID) -> Void, onBack: @escaping () -> Void) {
        self.store=store; self.id=list.id; self.isNew=isNew; self.onStart=onStart; self.onBack=onBack
        _form = State(initialValue:DraftEdit(title:isNew ? "" : list.title,emoji:list.emoji,category:list.category,accent:list.accent,items:list.items))
    }
    private var normalized: DraftNormalization {
        normalizeDraft(form,untitled:RankCopy.localized("Untitled list",locale:locale))
    }
    var body: some View {
        List {
            Section {
                HStack(spacing:Spacing.sp3) {
                    TextField("List emoji",text:$form.emoji)
                        .rankFont(.h1).multilineTextAlignment(.center)
                        .frame(width:Spacing.sp8).frame(minHeight:44)
                        .focused($focus,equals:"listEmoji")
                        .onChange(of:form.emoji) { _, value in if value.count > 1 { form.emoji=String(value.suffix(1)) } }
                    TextField("Untitled list",text:$form.title)
                        .rankFont(.h2).focused($focus,equals:"title")
                        .onChange(of:form.title) { _, value in if value.count > 60 { form.title=String(value.prefix(60)) } }
                        .accessibilityIdentifier("listTitle")
                }
                .foregroundStyle(Palette.ink)
                Picker("Category",selection:$form.category) {
                    ForEach(CategoryId.allCases,id:\.self) { category in
                        Text(category.title).tag(category)
                    }
                }
                .pickerStyle(.menu)
                .frame(minHeight:44)
                .onChange(of:form.category) { previous, next in
                    if form.emoji == previous.emoji || form.emoji.isEmpty { form.emoji=next.emoji }
                }
                VStack(alignment:.leading,spacing:Spacing.sp2) {
                    Text("List color").rankFont(.small).foregroundStyle(Palette.ink2)
                    LazyVGrid(columns:Array(repeating:GridItem(.flexible(minimum:44),spacing:Spacing.sp1),count:dynamicType.isAccessibilitySize ? 3 : 6),spacing:Spacing.sp2) {
                        ForEach(AccentId.allCases,id:\.self) { accent in
                            Button {
                                form.accent=accent
                            } label: {
                                ZStack {
                                    Circle().fill(accent.color).frame(width:Spacing.sp6,height:Spacing.sp6)
                                    if form.accent == accent { Image(systemName:"checkmark").foregroundStyle(accent.contrastingColor).fontWeight(.bold) }
                                }.frame(minWidth:44,minHeight:44).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text(accent.title))
                            .accessibilityAddTraits(form.accent == accent ? .isSelected : [])
                        }
                    }
                }
            }
            .listRowBackground(Palette.surface)
            Section {
                ForEach($form.items) { $item in
                    itemRow($item)
                }
                .onMove { from,to in form.items.move(fromOffsets:from,toOffset:to) }
                .listRowBackground(Palette.surface)
                if form.items.count < 64 {
                    Button {
                        focus=nil
                        let item=Item(name:"",seed:form.items.count+1)
                        form.items.append(item)
                        focus=item.id
                    } label: {
                        Label("Add item",systemImage:"plus").rankFont(.h3).frame(minHeight:44)
                    }
                    .foregroundStyle(Palette.redText)
                    .accessibilityIdentifier("addItem")
                    .listRowBackground(Palette.surface)
                    Button { focus = nil; pasteSheet = true } label: {
                        Label("Paste a list", systemImage: "doc.on.clipboard").rankFont(.h3).frame(minHeight: 44)
                    }.foregroundStyle(Palette.redText).accessibilityIdentifier("pasteList")
                        .listRowBackground(Palette.surface)
                } else {
                    Text("That's the max — 64 items").rankFont(.small).foregroundStyle(Palette.ink2)
                }
            } header: {
                HStack {
                    Text("Items").rankFont(.h3)
                    Spacer()
                    Text(verbatim:RankCopy.editorCount(normalized.edit.items.count,locale:locale)).rankFont(.micro)
                }.foregroundStyle(Palette.ink2)
            }
            if normalized.duplicatesSkipped > 0 {
                Text(verbatim:RankCopy.duplicates(normalized.duplicatesSkipped,locale:locale))
                    .rankFont(.small).foregroundStyle(Palette.redText)
                    .listRowBackground(Palette.bg)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(ArenaBackground())
        .scrollDismissesKeyboard(.interactively)
        .environment(\.editMode,.constant(moving ? .active : .inactive))
        .navigationTitle(isNew ? "New list" : "Edit list")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement:.topBarLeading) {
                Button { finish(start:false) } label: { Label("Back",systemImage:"chevron.left").labelStyle(.iconOnly).frame(minWidth:44,minHeight:44) }
                    .disabled(busy)
            }
            ToolbarItem(placement:.topBarTrailing) {
                Button { focus=nil; moving.toggle() } label: { Text(moving ? "Done" : "Reorder").frame(minHeight:44) }
                    .disabled(form.items.count < 2)
            }
            ToolbarItemGroup(placement:.keyboard) {
                Spacer()
                Button("Done") { focus=nil }
            }
        }
        .safeAreaInset(edge:.bottom) {
            VStack(spacing:Spacing.sp2) {
                if normalized.edit.items.count < 2 {
                    Text("Add at least 2 items to duel").rankFont(.small).foregroundStyle(Palette.ink2)
                } else {
                    Text(verbatim:RankCopy.estimate(items:normalized.edit.items.count,duels:store.estimateFullDuels(normalized.edit.items.count),locale:locale))
                        .rankFont(.small).foregroundStyle(Palette.ink2)
                }
                Button("Start ranking") { finish(start:true) }
                    .buttonStyle(RankButtonStyle())
                    .disabled(normalized.edit.items.count < 2 || busy)
                    .accessibilityIdentifier("startRanking")
            }
            .padding(Spacing.sp4).background(Palette.bg)
        }
        .photosPicker(isPresented: $photoPicker, selection: $selectedPhoto, matching: .images)
        .onChange(of: selectedPhoto) { _, value in
            if let value, let photoTarget { Task { await loadPhoto(value, target: photoTarget) } }
        }
        .alert("Unable to load photo", isPresented: $photoError) { Button("OK", role: .cancel) {} }
        .sheet(isPresented: $pasteSheet) {
            PasteListView(existing: normalized.edit.items) { items in
                form.items = normalized.edit.items
                form.items += items.enumerated().map { index, item in
                    Item(name: item.name, emoji: item.emoji, seed: form.items.count + index + 1)
                }
            }
        }
        .onChange(of:form) { _, newValue in _ = store.updateDraft(id,edit:newValue,untitled:RankCopy.localized("Untitled list",locale:locale)) }
        .onDisappear { Task { await store.flushSave() } }
        .confirmationDialog("Delete item?",isPresented:$showDelete,titleVisibility:.visible) {
            Button("Delete",role:.destructive) {
                if let deleteID {
                    let old = form.items.first { $0.id == deleteID }?.photo
                    form.items.removeAll { $0.id == deleteID }
                    persistPhotoChange(old)
                }
                deleteID=nil
            }
            Button("Cancel",role:.cancel) { deleteID=nil }
        }
    }
    private func itemRow(_ item: Binding<Item>) -> some View {
        let id=item.wrappedValue.id
        let index=form.items.firstIndex { $0.id == id } ?? 0
        return HStack(spacing:Spacing.sp2) {
            if item.wrappedValue.photo != nil {
                ItemGlyph(item: item.wrappedValue, size: 44, photos: store.photos)
            } else {
            TextField("Item emoji",text:Binding(get:{item.wrappedValue.emoji ?? ""},set:{item.wrappedValue.emoji=$0.isEmpty ? nil : String($0.suffix(1))}),prompt:Text(Image(systemName:"face.smiling")).foregroundStyle(Palette.ink3))
                .rankFont(.h2)
                .multilineTextAlignment(.center)
                .frame(width:44).frame(minHeight:44)
                .focused($focus,equals:"emoji-"+id)
            }
            TextField("Item name",text:item.name)
                .rankFont(.body)
                .frame(minHeight:44)
                .focused($focus,equals:id)
                .submitLabel(.done)
                .onSubmit { focus=nil }
                .onChange(of:item.wrappedValue.name) { _,value in if value.count > 40 { item.wrappedValue.name=String(value.prefix(40)) } }
                .accessibilityIdentifier("itemName-\(index)")
            Menu {
                Button("Choose photo", systemImage: "photo") {
                    focus = nil; photoTarget = id; selectedPhoto = nil; photoPicker = true
                }
                if let old = item.wrappedValue.photo {
                    Button("Remove photo", systemImage: "photo.badge.minus") {
                        item.wrappedValue.photo = nil
                        persistPhotoChange(old)
                    }
                }
                Button("Move up",systemImage:"arrow.up") { if index > 0 { form.items.swapAt(index,index-1) } }.disabled(index == 0)
                Button("Move down",systemImage:"arrow.down") { if index+1 < form.items.count { form.items.swapAt(index,index+1) } }.disabled(index+1 >= form.items.count)
                Button("Delete item",systemImage:"trash",role:.destructive) { deleteID=id; showDelete=true }
            } label: {
                Image(systemName:"ellipsis.circle").font(.system(size:24)).frame(width:44,height:44)
            }
            .accessibilityLabel("Item actions")
        }.foregroundStyle(Palette.ink)
    }
    private func persistPhotoChange(_ old: String?) {
        guard let old else { return }
        _ = store.updateDraft(id, edit: form, untitled: RankCopy.localized("Untitled list", locale: locale))
        Task { if await store.flushSave() { await store.discardPhotoIfUnreferenced(old) } }
    }
    private func loadPhoto(_ selection: PhotosPickerItem, target: ID) async {
        do {
            guard let bytes = try await selection.loadTransferable(type: Data.self) else { throw PhotoStoreError.invalidImage }
            let key = try await store.photos.put(bytes)
            guard let index = form.items.firstIndex(where: { $0.id == target }) else {
                await store.discardPhotoIfUnreferenced(key); return
            }
            let old = form.items[index].photo
            form.items[index].photo = key
            _ = store.updateDraft(id, edit: form, untitled: RankCopy.localized("Untitled list", locale: locale))
            if await store.flushSave(), let old { await store.discardPhotoIfUnreferenced(old) }
        } catch { photoError = true }
        selectedPhoto = nil
    }
    private func finish(start: Bool) {
        guard !busy else { return }
        focus=nil
        moving=false
        busy=true
        _ = store.updateDraft(id,edit:form,untitled:RankCopy.localized("Untitled list",locale:locale))
        Task {
            defer { busy=false }
            guard await store.flushSave() else { return }
            if start { onStart(id) } else { onBack() }
        }
    }
}
