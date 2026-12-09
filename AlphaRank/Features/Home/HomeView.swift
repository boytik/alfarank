import SwiftUI

struct HomeView:View {
    let store:AppStore
    let onNew:()->Void
    let onTemplates:()->Void
    let onSurprise:()->Void
    let onOpen:(RankList)->Void
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicType
    @State private var deleteTarget:RankList?
    @State private var confirmDelete=false
    private var lists:[RankList] {
        store.data.lists.filter{$0.status != .archived}.sorted {
            if $0.pinned != $1.pinned { return $0.pinned }
            if $0.updatedAt != $1.updatedAt { return $0.updatedAt>$1.updatedAt }
            return $0.id<$1.id
        }
    }
    var body:some View {
        ScrollView {
            VStack(spacing:Spacing.sp5) {
                if lists.isEmpty {
                    empty
                } else {
                    LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:Spacing.sp3,alignment:.top),count:dynamicType.isAccessibilitySize ? 1 : 2),spacing:Spacing.sp3) {
                        ForEach(lists) { list in listCard(list) }
                    }
                }
            }
            .padding(Spacing.sp4).frame(maxWidth:520)
            .frame(maxWidth:.infinity)
        }
        .background(ArenaBackground())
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
        .confirmationDialog("Delete list?",isPresented:$confirmDelete,titleVisibility:.visible) {
            Button("Delete",role:.destructive) {
                if let deleteTarget {
                    Task { _=await store.deleteList(deleteTarget.id);self.deleteTarget=nil }
                }
            }
            Button("Cancel",role:.cancel) { deleteTarget=nil }
        } message: {
            if let deleteTarget { Text(verbatim:deleteTarget.title) }
        }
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
        .padding(.vertical,Spacing.sp8)
        .foregroundStyle(Palette.ink)
    }
    private func listCard(_ list:RankList)->some View {
        RankCard {
            VStack(alignment:.leading,spacing:Spacing.sp2) {
                HStack {
                    Text(verbatim:list.emoji.isEmpty ? list.category.emoji : list.emoji)
                        .font(.system(size:Spacing.sp6)).accessibilityHidden(true)
                    Spacer(minLength:0)
                    Menu {
                        Button("Delete",systemImage:"trash",role:.destructive) { deleteTarget=list;confirmDelete=true }
                    } label: {
                        Image(systemName:"ellipsis.circle").font(.system(size:24)).frame(width:44,height:44)
                    }.accessibilityLabel("List actions")
                }
                Button { onOpen(list) } label: {
                    VStack(alignment:.leading,spacing:Spacing.sp3) {
                        Text(verbatim:list.title).rankFont(.h2).foregroundStyle(Palette.ink)
                            .fixedSize(horizontal:false,vertical:true)
                            .frame(maxWidth:.infinity,alignment:.leading)
                        Text(verbatim:RankCopy.itemCount(list.activeItems.count,locale:locale)).rankFont(.small).foregroundStyle(Palette.ink2)
                        status(list)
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
        case .archived: EmptyView()
        }
    }
}
