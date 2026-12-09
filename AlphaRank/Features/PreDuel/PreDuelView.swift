import SwiftUI

struct PreDuelView: View {
    let store: AppStore
    let id: ID
    let onDuel: () -> Void
    let onEdit: () -> Void
    let onRestart: () -> Void
    @Environment(\.locale) private var locale
    @State private var confirmRestart=false
    @State private var busy=false
    var body: some View {
        if let list=store.list(id) {
            ScrollView {
                VStack(alignment:.leading,spacing:Spacing.sp5) {
                    header(list)
                    if list.status == .ranking {
                        RankCard {
                            VStack(alignment:.leading,spacing:Spacing.sp3) {
                                Text("In progress").rankFont(.h3)
                                RankProgress(completed:list.currentPhaseDuels.count,total:store.estimatedPhaseDuels(list))
                                Text(verbatim:RankCopy.continueProgress(list.currentPhaseDuels.count,total:store.estimatedPhaseDuels(list),locale:locale))
                                    .rankFont(.small).foregroundStyle(Palette.ink2)
                            }
                        }
                    } else {
                        RankCard {
                            VStack(alignment:.leading,spacing:Spacing.sp2) {
                                Text("Full ranking").rankFont(.h2)
                                Text("The whole list, best to worst.").rankFont(.body).foregroundStyle(Palette.ink2)
                            }
                        }
                    }
                    VStack(alignment:.leading,spacing:Spacing.sp3) {
                        Text("Items").rankFont(.h3)
                        RankCard {
                            VStack(alignment:.leading,spacing:Spacing.sp3) {
                                ForEach(list.activeItems) { item in
                                    HStack(spacing:Spacing.sp3) {
                                        Text(verbatim:item.seed.formatted(.number.locale(locale))).rankFont(.h3).monospacedDigit()
                                            .foregroundStyle(Palette.ink3)
                                            .frame(minWidth:Spacing.sp5)
                                        ItemGlyph(item:item,size:28,photos:store.photos)
                                        Text(verbatim:item.name).rankFont(.body).frame(maxWidth:.infinity,alignment:.leading)
                                    }
                                    if item.id != list.activeItems.last?.id { Divider().overlay(Palette.line) }
                                }
                            }
                        }
                    }
                }
                .padding(Spacing.sp4).frame(maxWidth:520)
            }
            .background(ArenaBackground())
            .navigationTitle("Before duels")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if list.status == .ranking {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(action: onEdit) { Label("Edit list", systemImage: "pencil").labelStyle(.iconOnly).frame(minWidth: 44, minHeight: 44) }
                    }
                }
            }
            .safeAreaInset(edge:.bottom) {
                VStack(spacing:Spacing.sp2) {
                    if list.status == .ranking {
                        Button("Continue") { proceed(restart:false) }.buttonStyle(RankButtonStyle()).accessibilityIdentifier("continueDueling")
                        Button("Start over") { confirmRestart=true }.buttonStyle(RankButtonStyle(kind:.secondary))
                    } else {
                        Button("Start dueling") { proceed(restart:false) }.buttonStyle(RankButtonStyle()).accessibilityIdentifier("startDueling")
                            .disabled(list.activeItems.count < 2)
                    }
                }
                .disabled(busy)
                .padding(Spacing.sp4)
                .background(Palette.bg)
            }
            .confirmationDialog("Start over?",isPresented:$confirmRestart,titleVisibility:.visible) {
                Button("Start over",role:.destructive) { proceed(restart:true) }
                Button("Cancel",role:.cancel) {}
            } message: { Text("Your answers for this ranking will be removed.") }
        } else { StateRecoveryView(store: store, restart: onRestart) }
    }
    private func header(_ list:RankList) -> some View {
        VStack(alignment:.leading,spacing:Spacing.sp3) {
            Text(verbatim:list.emoji.isEmpty ? list.category.emoji : list.emoji)
                .font(.system(size:Spacing.sp7))
                .accessibilityHidden(true)
            Text(verbatim:list.title).rankFont(.display)
            Text(verbatim:RankCopy.estimate(items:list.activeItems.count,duels:store.estimatedPhaseDuels(list),locale:locale))
                .rankFont(.body).foregroundStyle(Palette.ink2)
            Text(verbatim:RankCopy.timeEstimate(duels:store.estimatedPhaseDuels(list),locale:locale))
                .rankFont(.small).foregroundStyle(Palette.ink3)
        }
        .frame(maxWidth:.infinity,alignment:.leading)
        .foregroundStyle(Palette.ink)
    }
    private func proceed(restart:Bool) {
        guard !busy, let list=store.list(id) else { return }
        busy=true
        Task {
            defer { busy=false }
            if list.status == .ranking && !restart {
                if await store.flushSave() { onDuel() }
            } else if await store.startRanking(id,restart:restart) { onDuel() }
        }
    }
}
