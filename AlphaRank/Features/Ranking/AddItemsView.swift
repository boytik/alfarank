import SwiftUI

struct AddItemsView:View {
    let store:AppStore
    let list:RankList
    let replaceManualOrder:Bool
    let onStarted:()->Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @FocusState private var focus:ID?
    @State private var rows:[Item]=[Item(name:"",seed:1)]
    @State private var busy=false
    private var preview:InsertionPreview { store.previewInsertion(list,items:rows) }
    var body:some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:Spacing.sp4) {
                    Text("Add items").rankFont(.h1)
                    Text(verbatim:RankCopy.slotEstimate(preview.estimatedDuels,locale:locale))
                        .rankFont(.body).foregroundStyle(Palette.ink2)
                    RankCard {
                        VStack(spacing:Spacing.sp3) {
                            ForEach($rows) { $item in
                                HStack(spacing:Spacing.sp2) {
                                    TextField("Item emoji",text:Binding(get:{item.emoji ?? ""},set:{item.emoji=$0.isEmpty ? nil : String($0.suffix(1))}),prompt:Text(Image(systemName:"face.smiling")).foregroundStyle(Palette.ink3))
                                        .rankFont(.h2).frame(width:44).frame(minHeight:44)
                                    TextField("Item name",text:$item.name)
                                        .rankFont(.body).frame(minHeight:44)
                                        .focused($focus,equals:item.id)
                                        .submitLabel(.done)
                                        .onSubmit { focus=nil }
                                        .onChange(of:item.name){_,value in if value.count>40 { item.name=String(value.prefix(40)) } }
                                    Button {
                                        let itemID=item.id
                                        rows.removeAll { $0.id==itemID }
                                        if rows.isEmpty { rows=[Item(name:"",seed:1)] }
                                    } label: {
                                        Label("Remove row",systemImage:"minus.circle").labelStyle(.iconOnly).frame(width:44,height:44)
                                    }.buttonStyle(.plain)
                                }
                            }
                            if list.items.count+rows.count<64 {
                                Button {
                                    let item=Item(name:"",seed:rows.count+1)
                                    rows.append(item);focus=item.id
                                } label: {
                                    Label("Add item",systemImage:"plus").rankFont(.h3).frame(minHeight:44)
                                }.foregroundStyle(Palette.redText)
                            } else { Text("That's the max — 64 items").rankFont(.small).foregroundStyle(Palette.ink2) }
                        }
                    }
                    if preview.duplicatesSkipped>0 {
                        Text(verbatim:RankCopy.duplicates(preview.duplicatesSkipped,locale:locale)).rankFont(.small).foregroundStyle(Palette.redText)
                    }
                }.padding(Spacing.sp4).frame(maxWidth:520)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(ArenaBackground())
            .navigationTitle("Add items").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement:.cancellationAction) {
                    Button("Cancel") { dismiss() }.disabled(busy)
                }
                ToolbarItemGroup(placement:.keyboard) {
                    Spacer();Button("Done"){focus=nil}
                }
            }
            .safeAreaInset(edge:.bottom) {
                Button("Start dueling") {
                    guard !busy else { return }
                    focus=nil;busy=true
                    Task {
                        let started=await store.beginInsertion(list.id,items:rows,replaceManualOrder:replaceManualOrder)
                        busy=false
                        if started { dismiss();onStarted() }
                    }
                }.buttonStyle(RankButtonStyle())
                    .disabled(preview.items.isEmpty || busy)
                    .accessibilityIdentifier("startInsertion")
                    .padding(Spacing.sp4).background(Palette.bg)
            }
        }
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(busy)
    }
}
