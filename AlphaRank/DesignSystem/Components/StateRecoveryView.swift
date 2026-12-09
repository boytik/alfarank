import SwiftUI

struct RecoveryBanner: View {
    let store: AppStore
    var body: some View {
        if !store.recoveryFiles.isEmpty {
            RankCard {
                HStack(alignment: .top, spacing: Spacing.sp3) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Palette.redText).accessibilityHidden(true)
                    Text("Your data couldn't be read. A copy was saved — export it from Settings.")
                        .rankFont(.small).foregroundStyle(Palette.ink)
                }
            }
        }
    }
}
struct StateRecoveryView: View {
    let store: AppStore
    let restart: () -> Void
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.sp4) {
                Image(systemName: "exclamationmark.triangle").rankFont(.display).foregroundStyle(Palette.redText).accessibilityHidden(true)
                Text("Something went wrong").rankFont(.h1)
                if store.storageFull { Text("Storage is full — export a backup and remove some photos").rankFont(.body) }
                Button("Restart", action: restart).buttonStyle(RankButtonStyle())
                if let url = store.rawDataURL {
                    ShareLink(item: url) { Label("Export data", systemImage: "square.and.arrow.up") }
                        .buttonStyle(RankButtonStyle(kind: .secondary))
                }
                ForEach(store.recoveryFiles, id: \.self) { url in
                    ShareLink(item: url) { Label("Export recovered data", systemImage: "square.and.arrow.up") }
                        .buttonStyle(RankButtonStyle(kind: .secondary))
                }
            }.padding(Spacing.sp4).frame(maxWidth: 520).frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
        }.background(ArenaBackground())
    }
}
