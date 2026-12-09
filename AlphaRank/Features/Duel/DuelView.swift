import SwiftUI

struct DuelView: View {
    let store:AppStore
    let id:ID
    let onPause:()->Void
    let onFinished:([ID], Int?)->Void
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @Environment(\.dynamicTypeSize) private var dynamicType
    @State private var controller:DuelController
    @State private var confirmPause=false
    @State private var leaving=false
    @State private var showContenders = false
    init(store:AppStore,id:ID,onPause:@escaping()->Void,onFinished:@escaping([ID], Int?)->Void) {
        self.store=store; self.id=id; self.onPause=onPause; self.onFinished=onFinished
        _controller=State(initialValue:DuelController(store:store,id:id))
    }
    var body:some View {
        GeometryReader { geometry in
            ScrollView {
                if let winner = controller.alphaWinner, let item = store.list(id)?.items.first(where: { $0.id == winner }) {
                    alphaMoment(item).frame(minHeight: geometry.size.height)
                } else if let list=store.list(id),let pair=controller.pair,
                   let top=list.items.first(where:{$0.id==pair.top}),
                   let bottom=list.items.first(where:{$0.id==pair.bottom}) {
                    let cardHeight=max(144,(geometry.size.height-190)/2)
                    VStack(spacing:Spacing.sp3) {
                        header(list,pair.ask)
                        VStack(spacing:Spacing.sp5) {
                            duelCard(top,top:true,height:cardHeight)
                            duelCard(bottom,top:false,height:cardHeight)
                        }
                        .overlay {
                            Text(verbatim:"VS").rankFont(.h2).monospacedDigit()
                                .foregroundStyle(Palette.surface)
                                .frame(width:56,height:56)
                                .background(Palette.ink,in:Circle())
                                .overlay(Circle().strokeBorder(Palette.bg,lineWidth:Spacing.sp1))
                                .rotationEffect(.degrees(-6))
                                .accessibilityHidden(true)
                                .allowsHitTesting(false)
                        }
                        .id(pair)
                        if pair.ask.allowTie {
                            Button("Too close") { choose(nil) }
                                .buttonStyle(RankButtonStyle(kind:.secondary))
                                .disabled(!controller.ready || controller.busy)
                                .accessibilityIdentifier("duelTie")
                        } else {
                            Text("A champion must be chosen")
                                .rankFont(.small).foregroundStyle(Palette.ink2)
                                .frame(minHeight:52).accessibilityIdentifier("noTie")
                        }
                    }
                    .padding(Spacing.sp4).frame(maxWidth:520)
                    .frame(minHeight:geometry.size.height,alignment:.top)
                } else if controller.invalid {
                    StateRecoveryView(store: store, restart: onPause)
                } else if !controller.finished {
                    ProgressView()
                }
            }
            .scrollIndicators(.hidden)
        }
        .background(ArenaBackground())
        .coachMarks(store, tips: duelTips)
        .navigationTitle("Duel")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden,for:.tabBar)
        .toolbar {
            ToolbarItem(placement:.topBarLeading) {
                Button { confirmPause=true } label: {
                    Label("Take a break",systemImage:"xmark").labelStyle(.iconOnly).frame(minWidth:44,minHeight:44)
                }.disabled(controller.busy || leaving).accessibilityIdentifier("duelPause")
            }
            ToolbarItem(placement:.topBarTrailing) {
                Button {
                    Task { await controller.undo() }
                } label: {
                    Label("Undo",systemImage:"arrow.uturn.backward").labelStyle(.iconOnly).frame(minWidth:44,minHeight:44)
                }
                .disabled(controller.busy || (store.list(id)?.currentPhaseDuels.last.map { $0.mode == .rematch } ?? true))
                .accessibilityIdentifier("duelUndo")
            }
        }
        .alert("Take a break? Your progress is saved.",isPresented:$confirmPause) {
            Button("Take a break") {
                leaving=true
                Task {
                    if await store.flushSave() { onPause() }
                    leaving=false
                }
            }
            Button("Keep dueling",role:.cancel) {}
        }
        .sheet(isPresented: $showContenders) {
            if let list = store.list(id) {
                ContendersView(list: list, photos: store.photos, completed: controller.completedCount,
                               total: controller.totalCount, onClose: { showContenders = false })
            }
        }
        .task {
            controller.refresh()
        }
        .onChange(of:controller.finished) { _, value in if value { onFinished(controller.insertedIDs, controller.rematchOrigin) } }
    }
    private var duelTips: [CoachTip] {
        guard let list = store.list(id), let ask = controller.pair?.ask else { return [] }
        var tips: [CoachTip] = []
        if ask.allowTie { tips.append(.duelTie) }
        if !list.currentPhaseDuels.isEmpty { tips.append(.duelUndo) }
        if ask.decidesAlpha { tips.append(.duelFinal) }
        return tips
    }
    private func header(_ list:RankList,_ ask:Ask)->some View {
        VStack(alignment:.leading,spacing:Spacing.sp2) {
            if ask.decidesAlpha {
                VStack(spacing: Spacing.sp1) {
                    Text("Grand final").rankFont(.h2).textCase(.uppercase)
                    Text("Winner takes #1").rankFont(.small)
                }.frame(maxWidth: .infinity)
                    .padding(Spacing.sp3).foregroundStyle(Palette.onGold)
                    .background(Palette.gold, in: RoundedRectangle(cornerRadius: Radius.sm))
                    .accessibilityIdentifier("grandFinal")
            }
            HStack {
                if ask.kind == .insert {
                    Text(verbatim:RankCopy.whereBelongs(list.items.first(where:{$0.id==ask.aId})?.name ?? "",locale:locale)).rankFont(.h3)
                } else {
                    Text(verbatim:RankCopy.round(store.roundLabel(list,ask:ask),locale:locale)).rankFont(.h3)
                }
                Spacer()
                Text(verbatim:list.title).rankFont(.micro).foregroundStyle(Palette.ink2)
            }
            Button { showContenders = true } label: {
                RankProgress(completed:controller.completedCount,total:controller.totalCount)
                    .frame(minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Progress")
                .accessibilityValue(Text(controller.totalCount > 0 ? min(1, Double(controller.completedCount) / Double(controller.totalCount)) : 0, format: .percent))
                .accessibilityHint("Contenders so far")
                .accessibilityIdentifier("duelProgress")
        }.foregroundStyle(Palette.ink)
    }
    private func alphaMoment(_ item: Item) -> some View {
        VStack(spacing: Spacing.sp4) {
            Image(systemName: "crown.fill").rankFont(.display).foregroundStyle(Palette.gold).accessibilityHidden(true)
            ItemGlyph(item: item, size: 128, photos: store.photos)
            Text(verbatim: String(format: RankCopy.localized("duel.yourAlpha", locale: locale), locale: locale, item.name))
                .rankFont(.h1).multilineTextAlignment(.center)
            let remaining = max(0, controller.totalCount - controller.completedCount)
            if remaining > 0 {
                Text(verbatim: String(format: RankCopy.localized("duel.placeRest", locale: locale), locale: locale, remaining))
                    .rankFont(.body).foregroundStyle(Palette.ink2).multilineTextAlignment(.center)
            }
        }.padding(Spacing.sp5).frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
            .overlay { ConfettiBurst(count: 48, duration: 1.2) }
            .accessibilityIdentifier("alphaMoment")
            .transition(.opacity)
    }
    private func duelCard(_ item:Item,top:Bool,height:CGFloat)->some View {
        let final = controller.pair?.ask.decidesAlpha == true
        let color = final ? Palette.gold : top ? Palette.red : Palette.blue
        let chosen=controller.selection == .winner(item.id)
        let rejected=controller.selection != nil && !chosen && controller.selection != .tie
        return Button { choose(item.id) } label: {
            VStack(spacing:Spacing.sp3) {
                ItemGlyph(item:item,size:dynamicType.isAccessibilitySize ? 64 : 96,photos:store.photos)
                Text(verbatim:item.name).rankFont(.h2).multilineTextAlignment(.center)
                    .fixedSize(horizontal:false,vertical:true)
                    .foregroundStyle(Palette.ink)
            }
            .padding(Spacing.sp4)
            .frame(maxWidth:.infinity,minHeight:height)
            .background(Palette.surface)
            .overlay(alignment:top ? .bottom : .top) { Rectangle().fill(color).frame(height:6) }
            .clipShape(CutCorner(top:top))
            .overlay(CutCorner(top:top).stroke(color,lineWidth:chosen || final ? Spacing.sp1 : 0))
            .opacity(rejected ? 0.4 : 1)
            .offset(y:rejected && !reducedMotion ? Spacing.sp2 : 0)
            .scaleEffect(reducedMotion ? 1 : chosen ? 1.02 : controller.selection == .tie ? 0.96 : 1)
            .animation(Motion.easeOut(reducedMotion ? Motion.fast : Motion.slow),value:controller.selection)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!controller.ready || controller.busy || leaving)
        .accessibilityLabel(Text(verbatim:item.name))
        .accessibilityHint(Text(verbatim:RankCopy.pickHint(item.name,locale:locale)))
        .accessibilityIdentifier(top ? "duelTop" : "duelBottom")
    }
    private func choose(_ winner:ID?) {
        Task { await controller.choose(winner,reducedMotion:reducedMotion) }
    }
}
extension DisplayedDuel: Hashable {
    func hash(into hasher:inout Hasher) {
        hasher.combine(top); hasher.combine(bottom); hasher.combine(ask.round)
    }
}
