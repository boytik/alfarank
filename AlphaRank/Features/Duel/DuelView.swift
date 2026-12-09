import SwiftUI

struct DuelView: View {
    let store:AppStore
    let id:ID
    let onPause:()->Void
    let onFinished:()->Void
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @Environment(\.dynamicTypeSize) private var dynamicType
    @State private var controller:DuelController
    @State private var confirmPause=false
    @State private var leaving=false
    init(store:AppStore,id:ID,onPause:@escaping()->Void,onFinished:@escaping()->Void) {
        self.store=store; self.id=id; self.onPause=onPause; self.onFinished=onFinished
        _controller=State(initialValue:DuelController(store:store,id:id))
    }
    var body:some View {
        GeometryReader { geometry in
            ScrollView {
                if let list=store.list(id),let pair=controller.pair,
                   let top=list.items.first(where:{$0.id==pair.top}),
                   let bottom=list.items.first(where:{$0.id==pair.bottom}) {
                    let cardHeight=max(144,(geometry.size.height-156)/2)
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
                }
            }
            .scrollIndicators(.hidden)
        }
        .background(ArenaBackground())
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
                .disabled(controller.busy || (store.list(id)?.currentPhaseDuels.isEmpty ?? true))
                .accessibilityIdentifier("duelUndo")
            }
        }
        .confirmationDialog("Take a break? Your progress is saved.",isPresented:$confirmPause,titleVisibility:.visible) {
            Button("Take a break") {
                leaving=true
                Task {
                    if await store.flushSave() { onPause() }
                    leaving=false
                }
            }
            Button("Keep dueling",role:.cancel) {}
        }
        .alert("Unable to save data",isPresented:Binding(get:{store.mutationFailed},set:{if !$0 {store.clearMutationFailure()}})) {
            Button("OK") { store.clearMutationFailure() }
        } message: { Text("Your answer was not saved. Please try again.") }
        .task {
            controller.refresh()
            if controller.finished { onFinished() }
        }
        .onChange(of:controller.finished) { _, value in if value { onFinished() } }
    }
    private func header(_ list:RankList,_ ask:Ask)->some View {
        VStack(alignment:.leading,spacing:Spacing.sp2) {
            HStack {
                if ask.kind == .insert {
                    Text("Insert item").rankFont(.h3)
                } else {
                    Text(verbatim:RankCopy.round(store.roundLabel(list,ask:ask),locale:locale)).rankFont(.h3)
                }
                Spacer()
                Text(verbatim:list.title).rankFont(.micro).foregroundStyle(Palette.ink2)
            }
            RankProgress(completed:list.currentPhaseDuels.count,total:store.estimatedPhaseDuels(list))
                .accessibilityIdentifier("duelProgress")
        }.foregroundStyle(Palette.ink)
    }
    private func duelCard(_ item:Item,top:Bool,height:CGFloat)->some View {
        let color=top ? Palette.red : Palette.blue
        let chosen=controller.selection == .winner(item.id)
        let rejected=controller.selection != nil && !chosen && controller.selection != .tie
        return Button { choose(item.id) } label: {
            VStack(spacing:Spacing.sp3) {
                ItemGlyph(item:item,size:dynamicType.isAccessibilitySize ? 64 : 96)
                Text(verbatim:item.name).rankFont(.h2).multilineTextAlignment(.center)
                    .fixedSize(horizontal:false,vertical:true)
                    .foregroundStyle(Palette.ink)
            }
            .padding(Spacing.sp4)
            .frame(maxWidth:.infinity,minHeight:height)
            .background(Palette.surface)
            .overlay(alignment:top ? .bottom : .top) { Rectangle().fill(color).frame(height:6) }
            .clipShape(CutCorner())
            .overlay(CutCorner().stroke(color,lineWidth:chosen ? Spacing.sp1 : 0))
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
