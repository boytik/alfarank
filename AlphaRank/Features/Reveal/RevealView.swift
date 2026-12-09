import SwiftUI

struct RevealView: View {
    let store: AppStore
    let id: ID
    let onRanking: () -> Void
    let onShare: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = 0
    @State private var skipped = false
    
    var body: some View {
        ScrollView {
            if let list = store.list(id), list.status == .done {
                let top = list.visibleOrder.prefix(3).compactMap { id in list.items.first { $0.id == id } }
                VStack(spacing: Spacing.sp5) {
                    Text("Your Alpha").rankFont(.display).textCase(.uppercase).foregroundStyle(Palette.gold)
                    Text(verbatim: list.title).rankFont(.h2).multilineTextAlignment(.center)
                    if let winner = top.first {
                        Text(verbatim: winner.name).rankFont(.display).multilineTextAlignment(.center)
                            .opacity(stage >= 3 ? 1 : 0)
                    }
                    RankPodium(items: top, photos: store.photos, stage: stage)
                    if stage >= 5 {
                        Button("See full ranking", action: onRanking).buttonStyle(RankButtonStyle())
                            .accessibilityIdentifier("seeFullRanking")
                        Button("Share", action: onShare).buttonStyle(RankButtonStyle(kind: .secondary))
                    } else {
                        Button("Skip animation") { finish() }.buttonStyle(RankButtonStyle(kind: .ghost))
                    }
                }.padding(Spacing.sp5).frame(maxWidth: 520).frame(maxWidth: .infinity)
                    .overlay { if stage >= 4 && !skipped { ConfettiBurst(count: 120, duration: 1.5) } }
                    .contentShape(Rectangle()).simultaneousGesture(TapGesture().onEnded { if stage < 5 { finish() } })
            } else { StateRecoveryView(store: store, restart: onRanking) }
        }.background(ArenaBackground())
            .navigationTitle("Alpha reveal").navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true).toolbar(.hidden, for: .tabBar)
            .task {
                if reduceMotion {
                    withAnimation(.easeIn(duration: 0.4)) { stage = 5 }
                    return
                }
                for delay in [300,200,300,500,300] {
                    do { try await Task.sleep(for: .milliseconds(delay)) } catch { return }
                    guard !skipped else { return }
                    stage += 1
                }
            }
    }
    private func finish() { skipped = true; stage = 5 }
}
