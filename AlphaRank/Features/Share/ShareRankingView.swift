import SwiftUI
import UIKit

struct ShareRankingView: View {
    let store: AppStore
    let id: ID
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @State private var format = ShareFormat.story
    @State private var rendered: UIImage?
    @State private var status: LocalizedStringKey?
    @State private var saving = false
    var body: some View {
        RankSheet {
            if let list = store.list(id) {
                VStack(spacing: Spacing.sp4) {
                    Text("Share").rankFont(.h1)
                    Picker("Format", selection: $format) {
                        ForEach(ShareFormat.allCases) { Text($0.title).tag($0) }
                    }.pickerStyle(.segmented)
                    if let rendered {
                        Image(uiImage: rendered).resizable().scaledToFit().frame(maxHeight: 320)
                            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
                            .accessibilityLabel("Ranking preview").accessibilityIdentifier("sharePreview")
                        ShareLink(item: Image(uiImage: rendered), preview: SharePreview("Alpha Rank", image: Image(uiImage: rendered))) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }.buttonStyle(RankButtonStyle())
                        Button("Save to photos") {
                            guard let data = rendered.pngData() else { return }
                            saving = true
                            Task {
                                do { try await NativePhotoLibrary().saveImage(data); status = "Saved to photos" }
                                catch { status = "Unable to save photo" }
                                saving = false
                            }
                        }.buttonStyle(RankButtonStyle(kind: .secondary)).disabled(saving)
                    } else { ProgressView().frame(minHeight: 180) }
                    Button("Copy text") {
                        UIPasteboard.general.string = ShareRenderer.text(list: list, locale: locale)
                        status = "Text copied"
                    }.buttonStyle(RankButtonStyle(kind: .secondary)).accessibilityIdentifier("copyShareText")
                    Button("Done") { dismiss() }.buttonStyle(RankButtonStyle(kind: .ghost)).accessibilityIdentifier("closeShare")
                    if let status { Text(status).rankFont(.small).foregroundStyle(Palette.ink2) }
                }.task(id: format) {
                    rendered = nil
                    let result = await ShareRenderer.render(list: list, format: format, photos: store.photos, locale: locale)
                    if !Task.isCancelled { rendered = result }
                }
            }
        }
    }
}
