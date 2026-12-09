import SwiftUI

struct RankingView:View {
    let store:AppStore
    let id:ID
    let noticeIDs:[ID]
    let rematchOrigin: Int?
    let onDismissNotice:()->Void
    let onStartInsertion:()->Void
    let onEdit:()->Void
    let onRestart:()->Void
    let onReplay: () -> Void
    let onShare: () -> Void
    let onStats: () -> Void
    let onRerank: (ID) -> Void
    let onDuplicate: (ID) -> Void
    @Environment(\.locale) private var locale
    @State private var moving=false
    @State private var busy=false
    @State private var addSheet=false
    @State private var confirmReplace=false
    @State private var replaceManual=false
    @State private var selectedItem: Item?
    @State private var confirmReset = false
    @State private var confirmDelete = false
    @State private var showUnranked = false
    @State private var rematchMessage: String?
    var body:some View {
        if let list=store.list(id),list.status == .done {
            let order=list.visibleOrder
            let tally = records(list.duels)
            let unranked = list.items.filter { !order.contains($0.id) }
            List {
                Section {
                    VStack(alignment:.leading,spacing:Spacing.sp2) {
                        Text(verbatim:list.emoji.isEmpty ? list.category.emoji : list.emoji)
                            .font(.system(size:Spacing.sp7)).accessibilityHidden(true)
                        Text(verbatim:list.title).rankFont(.display)
                        Text(verbatim:RankCopy.rankingSummary(items:order.count,duels:list.duels.filter{ !$0.voided }.count,timeMs:list.duels.filter{ !$0.voided }.reduce(0){$0+$1.decisionMs},locale:locale))
                            .rankFont(.small).foregroundStyle(Palette.ink2)
                            .accessibilityIdentifier("rankingSummary")
                        RankPodium(items: order.prefix(3).compactMap { id in list.items.first { $0.id == id } }, photos: store.photos)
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
                            rankRow(list,item:item,position:position,tier:tier,record:tally[item.id, default: Record()])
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
                if !unranked.isEmpty {
                    Section {
                        DisclosureGroup(isExpanded: $showUnranked) {
                            ForEach(unranked) { item in
                                Button { selectedItem = item } label: {
                                    HStack {
                                        ItemGlyph(item: item, size: 28, photos: store.photos)
                                        Text(verbatim: item.name)
                                    }.frame(minHeight: 44)
                                }.buttonStyle(.plain)
                            }
                        } label: {
                            Text(verbatim: String(format: RankCopy.localized("ranking.unranked", locale: locale), locale: locale, unranked.count))
                        }
                    }.listRowBackground(Palette.surface)
                }
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(Spacing.sp3)
            .scrollContentBackground(.hidden)
            .background(ArenaBackground())
            .coachMarks(store, tips: [.rankingDrag, .rankingTiers, .rankingShare])
            .navigationTitle("Ranking").navigationBarTitleDisplayMode(.inline)
            .environment(\.editMode,.constant(moving ? .active : .inactive))
            .toolbar {
                ToolbarItem(placement:.topBarTrailing) {
                    Menu {
                        Button("Edit list", systemImage: "pencil", action: onEdit)
                        Button("Duplicate", systemImage: "plus.square.on.square") { duplicate(list, rerank: false) }
                        Button("Re-rank", systemImage: "arrow.clockwise") { duplicate(list, rerank: true) }
                        Button("Archive", systemImage: "archivebox") {
                            Task { if await store.archiveList(id, archived: true) { onRestart() } }
                        }
                        Button("Replay reveal", systemImage: "crown", action: onReplay)
                        if list.tierCuts != nil {
                            Button("Reset to automatic", systemImage: "arrow.counterclockwise") {
                                Task { _ = await store.setTierCuts(id, cuts: nil) }
                            }
                        }
                        Button("Reset ranking", systemImage: "arrow.counterclockwise", role: .destructive) { confirmReset = true }
                        Button("Delete", systemImage: "trash", role: .destructive) { confirmDelete = true }
                    } label: { Image(systemName: "ellipsis.circle").frame(minWidth: 44, minHeight: 44) }
                    .accessibilityLabel("List actions")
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
                    if let notice = rematchMessage ?? notice(list) {
                        Text(verbatim:notice).rankFont(.small).foregroundStyle(Palette.surface)
                            .padding(Spacing.sp3).frame(maxWidth:.infinity)
                            .background(Palette.ink,in:RoundedRectangle(cornerRadius:Radius.md))
                            .accessibilityIdentifier("insertionNotice")
                            .task {
                                do { try await Task.sleep(for:.seconds(5));rematchMessage = nil;onDismissNotice() } catch {}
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
                    HStack(spacing: Spacing.sp2) {
                        Button("Share", action: onShare).buttonStyle(RankButtonStyle())
                            .accessibilityIdentifier("shareRanking")
                        Button("Stats", action: onStats).buttonStyle(RankButtonStyle(kind: .secondary))
                            .accessibilityIdentifier("rankingStats")
                    }
                }.padding(Spacing.sp4).background(Palette.bg)
            }
            .alert("Manual arrangement will be replaced by the duels' result.",isPresented:$confirmReplace) {
                Button("Continue") { replaceManual=true;addSheet=true }
                Button("Cancel",role:.cancel) {}
            }
            .confirmationDialog("Reset ranking?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Reset ranking", role: .destructive) { Task { if await store.resetCompletedRanking(id) { onRerank(id) } } }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog("Delete list?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) { Task { if await store.deleteForUndo(id) { onRestart() } } }
                Button("Cancel", role: .cancel) {}
            }
            .sheet(item: $selectedItem) { item in
                ItemDetailsView(store: store, listID: id, itemID: item.id,
                                onClose: { selectedItem = nil }, onDraft: { onDuplicate(id) }, onRematch: handleRematch)
            }
            .sheet(isPresented:$addSheet) {
                AddItemsView(store:store,list:list,replaceManualOrder:replaceManual,onStarted:onStartInsertion)
            }
        } else { StateRecoveryView(store: store, restart: onRestart) }
    }
    private func notice(_ list:RankList)->String? {
        guard let first=noticeIDs.first,let item=list.items.first(where:{$0.id==first}),let position=list.order.firstIndex(of:first) else { return nil }
        if let from = rematchOrigin { return movedText(item.name, from: from, to: position+1) }
        if noticeIDs.count==1 { return RankCopy.landed(item.name,position:position+1,locale:locale) }
        return RankCopy.placed(noticeIDs.count,locale:locale)
    }
    private func movedText(_ name: String, from: Int, to: Int) -> String {
        String(format: RankCopy.localized("rematch.moved", locale: locale), locale: locale, name, from, to)
    }
    private func handleRematch(_ outcome: RematchOutcome) {
        switch outcome {
        case .same: rematchMessage = RankCopy.localized("Same as before", locale: locale)
        case .tied: rematchMessage = RankCopy.localized("Tie recorded", locale: locale)
        case .pending: onStartInsertion()
        case .moved(let item, let from, let to):
            if let name = store.list(id)?.items.first(where: { $0.id == item })?.name {
                rematchMessage = movedText(name, from: from, to: to)
            }
        }
    }
    private func rankRow(_ list:RankList,item:Item,position:Int,tier:Tier,record:Record)->some View {
        let order=list.visibleOrder
        let newTier=position==0 || store.rankTier(list,position:position) != tier
        let count=store.rankTierCounts(list)[Tier.allCases.firstIndex(of:tier) ?? 0]
        return VStack(alignment:.leading,spacing:Spacing.sp1) {
            if newTier {
                HStack(spacing:Spacing.sp2) {
                    TierBadge(tier:tier)
                    Text(verbatim:count.formatted(.number.locale(locale))).rankFont(.micro).foregroundStyle(Palette.ink2)
                    Rectangle().fill(Palette.line).frame(height:1)
                    if let boundary = Tier.allCases.firstIndex(of: tier), boundary > 0 {
                        tierHandle(boundary, tier: tier)
                    }
                }
                .padding(.vertical,Spacing.sp1)
                .accessibilityElement(children:.contain)
                .accessibilityLabel(Text(verbatim:RankCopy.tierCount(tier,count:count,locale:locale)))
                .accessibilityIdentifier("tierHeader-"+tier.rawValue)
            }
            HStack(spacing:Spacing.sp2) {
                Rectangle().fill(tier.color).frame(width:Spacing.sp1)
                Button { selectedItem = item } label: {
                    HStack(spacing:Spacing.sp2) {
                    Text(verbatim:(position+1).formatted(.number.locale(locale))).rankFont(.h3).monospacedDigit()
                        .foregroundStyle(Palette.ink2).frame(minWidth:Spacing.sp6)
                    ItemGlyph(item:item,size:28,photos:store.photos).frame(minWidth:Spacing.sp6)
                    VStack(alignment: .leading, spacing: Spacing.sp1) {
                        Text(verbatim:item.name).rankFont(.body)
                        Text(verbatim: rankRecord(record)).rankFont(.micro).monospacedDigit().foregroundStyle(Palette.ink2)
                    }.frame(maxWidth:.infinity,alignment:.leading)
                    if position==0 {
                        Image(systemName:"crown.fill").foregroundStyle(Palette.gold).accessibilityHidden(true)
                    }
                }
                    .frame(minHeight:56)
                    .contentShape(Rectangle())
                }.buttonStyle(.plain)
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
    private func tierHandle(_ boundary: Int, tier: Tier) -> some View {
        Image(systemName: "line.3.horizontal.decrease")
            .foregroundStyle(Palette.ink2).frame(width: 44, height: 44)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 8).onEnded { value in
                let amount = Int((value.translation.height / 56).rounded())
                if amount != 0 { Task { _ = await store.shiftTierBoundary(id, boundary: boundary, delta: amount) } }
            })
            .accessibilityLabel("Tier boundary")
            .accessibilityValue(Text(verbatim: tier.rawValue))
            .accessibilityIdentifier("tierBoundary-\(boundary)")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: Task { _ = await store.shiftTierBoundary(id, boundary: boundary, delta: 1) }
                case .decrement: Task { _ = await store.shiftTierBoundary(id, boundary: boundary, delta: -1) }
                @unknown default: break
                }
            }
    }
    private func rankRecord(_ record: Record) -> String { "\(record.wins)–\(record.losses)–\(record.ties)" }
    private func duplicate(_ list: RankList, rerank: Bool) {
        let format = RankCopy.localized("library.copyTitle", locale: locale)
        let title = String(format: format, locale: locale, String(list.title.prefix(max(0, 60 - String(format: format, locale: locale, "").count))))
        Task {
            if let copy = await store.duplicateList(list.id, title: title) {
                if rerank { onRerank(copy) } else { onDuplicate(copy) }
            }
        }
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
