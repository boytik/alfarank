import SwiftUI

struct RankingView:View {
    let store:AppStore
    let id:ID
    let noticeIDs:[ID]
    let onDismissNotice:()->Void
    let onStartInsertion:()->Void
    let onEdit:()->Void
    let onRestart:()->Void
    let onReplay: () -> Void
    @Environment(\.locale) private var locale
    @State private var moving=false
    @State private var busy=false
    @State private var addSheet=false
    @State private var confirmReplace=false
    @State private var replaceManual=false
    var body:some View {
        if let list=store.list(id),list.status == .done {
            let order=list.visibleOrder
            List {
                Section {
                    VStack(alignment:.leading,spacing:Spacing.sp2) {
                        Text(verbatim:list.emoji.isEmpty ? list.category.emoji : list.emoji)
                            .font(.system(size:Spacing.sp7)).accessibilityHidden(true)
                        Text(verbatim:list.title).rankFont(.display)
                        Text(verbatim:RankCopy.rankingSummary(items:order.count,duels:list.duels.filter{ !$0.voided }.count,timeMs:list.duels.filter{ !$0.voided }.reduce(0){$0+$1.decisionMs},locale:locale))
                            .rankFont(.small).foregroundStyle(Palette.ink2)
                            .accessibilityIdentifier("rankingSummary")
                    }.frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,Spacing.sp2)
                    .listRowBackground(Palette.bg)
                    .listRowSeparator(.hidden)
                }
                if list.manualOrder != nil {
                    Section {
                        VStack(alignment:.leading,spacing:Spacing.sp2) {
                            Text("Manually adjusted").rankFont(.small).foregroundStyle(Palette.ink2)
                            Button("Reset to duels' order") { changeOrder(nil) }
                                .buttonStyle(RankButtonStyle(kind:.secondary))
                                .accessibilityIdentifier("resetOrder")
                        }
                        .listRowBackground(Palette.surface2)
                    }
                }
                Section {
                    ForEach(order,id:\.self) { itemID in
                        if let position=order.firstIndex(of:itemID),let item=list.items.first(where:{$0.id==itemID}),
                           let tier=store.rankTier(list,position:position+1) {
                            rankRow(list,item:item,position:position,tier:tier)
                                .listRowBackground(Palette.surface)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top:0,leading:Spacing.sp4,bottom:0,trailing:Spacing.sp4))
                        }
                    }
                    .onMove { from,to in
                        var next=order
                        next.move(fromOffsets:from,toOffset:to)
                        changeOrder(next)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(Spacing.sp3)
            .scrollContentBackground(.hidden)
            .background(ArenaBackground())
            .coachMarks(store, tips: [.rankingDrag])
            .navigationTitle("Ranking").navigationBarTitleDisplayMode(.inline)
            .environment(\.editMode,.constant(moving ? .active : .inactive))
            .toolbar {
                ToolbarItem(placement:.topBarTrailing) {
                    Menu {
                        Button("Replay reveal", systemImage: "crown", action: onReplay)
                    } label: { Image(systemName: "ellipsis.circle").frame(minWidth: 44, minHeight: 44) }
                    .accessibilityLabel("List actions")
                }
                ToolbarItem(placement:.topBarTrailing) {
                    Button(action: onEdit) {
                        Label("Edit list", systemImage: "pencil").labelStyle(.iconOnly).frame(minWidth: 44, minHeight: 44)
                    }
                }
                ToolbarItem(placement:.topBarTrailing) {
                    Button { moving.toggle() } label:{ Text(moving ? "Done" : "Reorder").frame(minHeight:44) }
                        .disabled(busy || order.count<2)
                        .accessibilityIdentifier("reorderRanking")
                }
            }
            .disabled(busy)
            .safeAreaInset(edge:.bottom) {
                VStack(spacing:Spacing.sp2) {
                    if let notice=notice(list) {
                        Text(verbatim:notice).rankFont(.small).foregroundStyle(Palette.surface)
                            .padding(Spacing.sp3).frame(maxWidth:.infinity)
                            .background(Palette.ink,in:RoundedRectangle(cornerRadius:Radius.md))
                            .accessibilityIdentifier("insertionNotice")
                            .task {
                                do { try await Task.sleep(for:.seconds(5));onDismissNotice() } catch {}
                            }
                    }
                    if list.items.count<64 {
                        Button {
                            if list.manualOrder != nil { confirmReplace=true }
                            else { replaceManual=false;addSheet=true }
                        } label: { Label("Add items",systemImage:"plus") }
                            .buttonStyle(RankButtonStyle(kind:.secondary))
                            .accessibilityIdentifier("addItems")
                    }
                }.padding(Spacing.sp4).background(Palette.bg)
            }
            .alert("Manual arrangement will be replaced by the duels' result.",isPresented:$confirmReplace) {
                Button("Continue") { replaceManual=true;addSheet=true }
                Button("Cancel",role:.cancel) {}
            }
            .sheet(isPresented:$addSheet) {
                AddItemsView(store:store,list:list,replaceManualOrder:replaceManual,onStarted:onStartInsertion)
            }
        } else { StateRecoveryView(store: store, restart: onRestart) }
    }
    private func notice(_ list:RankList)->String? {
        guard let first=noticeIDs.first,let item=list.items.first(where:{$0.id==first}),let position=list.order.firstIndex(of:first) else { return nil }
        if noticeIDs.count==1 { return RankCopy.landed(item.name,position:position+1,locale:locale) }
        return RankCopy.placed(noticeIDs.count,locale:locale)
    }
    private func rankRow(_ list:RankList,item:Item,position:Int,tier:Tier)->some View {
        let order=list.visibleOrder
        let newTier=position==0 || store.rankTier(list,position:position) != tier
        let count=store.rankTierCounts(list)[Tier.allCases.firstIndex(of:tier) ?? 0]
        return VStack(alignment:.leading,spacing:Spacing.sp1) {
            if newTier {
                HStack(spacing:Spacing.sp2) {
                    TierBadge(tier:tier)
                    Text(verbatim:count.formatted(.number.locale(locale))).rankFont(.micro).foregroundStyle(Palette.ink2)
                    Rectangle().fill(Palette.line).frame(height:1)
                }
                .padding(.vertical,Spacing.sp2)
                .accessibilityElement(children:.ignore)
                .accessibilityLabel(Text(verbatim:RankCopy.tierCount(tier,count:count,locale:locale)))
                .accessibilityIdentifier("tierHeader-"+tier.rawValue)
            }
            HStack(spacing:Spacing.sp2) {
                Rectangle().fill(tier.color).frame(width:Spacing.sp1)
                HStack(spacing:Spacing.sp2) {
                    Text(verbatim:(position+1).formatted(.number.locale(locale))).rankFont(.h3).monospacedDigit()
                        .foregroundStyle(Palette.ink2).frame(minWidth:Spacing.sp6)
                    ItemGlyph(item:item,size:28,photos:store.photos).frame(minWidth:Spacing.sp6)
                    Text(verbatim:item.name).rankFont(.body)
                        .frame(maxWidth:.infinity,alignment:.leading)
                    if position==0 {
                        Image(systemName:"crown.fill").foregroundStyle(Palette.gold).accessibilityHidden(true)
                    }
                }
                .frame(minHeight:56)
                .accessibilityElement(children:.ignore)
                .accessibilityLabel(Text(verbatim:RankCopy.rankRow(position+1,name:item.name,tier:tier,locale:locale)))
                .accessibilityIdentifier("rankingRow-\(position+1)")
                Menu {
                    Button("Move up",systemImage:"arrow.up") {
                        var next=order; next.swapAt(position,position-1);changeOrder(next)
                    }.disabled(position==0)
                    Button("Move down",systemImage:"arrow.down") {
                        var next=order; next.swapAt(position,position+1);changeOrder(next)
                    }.disabled(position+1>=order.count)
                } label:{
                    Image(systemName:"ellipsis.circle").font(.system(size:24)).frame(width:44,height:44)
                }.accessibilityLabel("Item actions").accessibilityIdentifier("rankActions-\(position+1)")
            }
            if position+1<order.count,store.areTied(list,item.id,order[position+1]) {
                Text(verbatim:"=").rankFont(.h3).foregroundStyle(Palette.ink3)
                    .padding(.leading,Spacing.sp5).accessibilityLabel("Tie")
            }
        }
        .foregroundStyle(Palette.ink)
    }
    private func changeOrder(_ order:[ID]?) {
        guard !busy else { return }
        busy=true
        Task {
            _=await store.setManualOrder(id,order:order)
            busy=false
        }
    }
}
