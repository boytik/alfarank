import SwiftUI

struct RankedListEditorView: View {
    let store: AppStore
    let list: RankList
    let onSaved: () -> Void
    @Environment(\.locale) private var locale
    @State private var edit: DraftEdit
    @State private var busy = false
    @State private var deleteTarget: ID?
    @State private var confirmDelete = false

    init(store: AppStore, list: RankList, onSaved: @escaping () -> Void) {
        self.store = store; self.list = list; self.onSaved = onSaved
        _edit = State(initialValue: DraftEdit(title: list.title, emoji: list.emoji, category: list.category, accent: list.accent, items: list.items))
    }
    private var valid: Bool {
        let clean = normalizeDraft(edit)
        return clean.duplicatesSkipped == 0 && clean.edit.items.count == edit.items.count
    }
    var body: some View {
        Form {
            Section {
                TextField("Untitled list", text: $edit.title).rankFont(.h2).frame(minHeight: 44)
                    .onChange(of: edit.title) { _, value in edit.title = String(value.prefix(60)) }
                TextField("List emoji", text: $edit.emoji).rankFont(.h2).frame(minHeight: 44)
                    .onChange(of: edit.emoji) { _, value in edit.emoji = String(value.suffix(1)) }
                Picker("Category", selection: $edit.category) {
                    ForEach(CategoryId.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                Picker("List color", selection: $edit.accent) {
                    ForEach(AccentId.allCases, id: \.self) { accent in
                        Label { Text(accent.title) } icon: { Circle().fill(accent.color).frame(width: 20, height: 20) }.tag(accent)
                    }
                }
            }
            if list.status == .done {
                Section("Items") {
                    ForEach($edit.items) { $item in
                        HStack(spacing: Spacing.sp2) {
                            ItemGlyph(item: item, size: 36, photos: store.photos)
                            TextField("Item name", text: $item.name).rankFont(.body).frame(minHeight: 44)
                                .onChange(of: item.name) { _, value in item.name = String(value.prefix(40)) }
                            Button(role: .destructive) {
                                deleteTarget = item.id; confirmDelete = true
                            } label: {
                                Label("Delete item", systemImage: "trash").labelStyle(.iconOnly).frame(width: 44, height: 44)
                            }.buttonStyle(.plain).foregroundStyle(Palette.redText)
                        }
                    }
                    if !valid { Text("Item names must be unique and non-empty.").rankFont(.small).foregroundStyle(Palette.redText) }
                    if edit.items.count < 2 { Text("This list will become a draft.").rankFont(.small).foregroundStyle(Palette.ink2) }
                }
            }
        }
        .scrollContentBackground(.hidden).background(ArenaBackground())
        .navigationTitle("Edit list").navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            Button("Save") {
                busy = true
                Task {
                    if await store.updateRankedList(list.id, edit: edit, untitled: RankCopy.localized("Untitled list", locale: locale)) { onSaved() }
                    busy = false
                }
            }.buttonStyle(RankButtonStyle()).disabled(!valid || busy)
                .accessibilityIdentifier("saveRankedEdit")
                .padding(Spacing.sp4).background(Palette.bg)
        }
        .confirmationDialog("Delete item?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let deleteTarget { edit.items.removeAll { $0.id == deleteTarget } }
                deleteTarget = nil
            }
            Button("Cancel", role: .cancel) { deleteTarget = nil }
        }
        .disabled(busy)
    }
}
