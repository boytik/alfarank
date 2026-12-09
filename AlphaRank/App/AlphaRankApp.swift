import SwiftUI

@main
struct AlphaRankApp: App {
    @AppStorage("foundationTheme") private var theme: Theme = .system
    var body: some Scene {
        WindowGroup {
            ScrollView {
                VStack(spacing: Spacing.sp5) {
                    Text("Alpha Rank").rankFont(.display)
                    Picker("Theme", selection: $theme) {
                        ForEach(Theme.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }.padding(Spacing.sp4)
            }
            .foregroundStyle(Palette.ink)
            .background(ArenaBackground())
            .preferredColorScheme(theme.colorScheme)
        }
    }
}
