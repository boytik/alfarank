import SwiftUI

struct PasteListView: View {
    let existing: [Item]
    let onAdd: ([ParsedItem]) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var input = ""
    private var parsed: ParsedList {
        parseList(input, existingNames: existing.map(\.name), existingCount: existing.count)
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.sp4) {
                    Text("Paste a list").rankFont(.h1)
                    Text("Enter one item per line, or separate items with commas.").rankFont(.body).foregroundStyle(Palette.ink2)
                    Text(verbatim: String(format: RankCopy.localized("paste.found", locale: locale), locale: locale, parsed.items.count))
                        .rankFont(.h3).accessibilityIdentifier("pasteCount")
                    if parsed.duplicatesSkipped > 0 {
                        Text(verbatim: RankCopy.duplicates(parsed.duplicatesSkipped, locale: locale)).rankFont(.small).foregroundStyle(Palette.ink2)
                    }
                    if parsed.overLimit > 0 {
                        Text(verbatim: String(format: RankCopy.localized("paste.overLimit", locale: locale), locale: locale, parsed.overLimit))
                            .rankFont(.small).foregroundStyle(Palette.redText)
                    }
                    if parsed.paragraphsSkipped > 0 {
                        Text(verbatim: String(format: RankCopy.localized("paste.paragraphs", locale: locale), locale: locale, parsed.paragraphsSkipped))
                            .rankFont(.small).foregroundStyle(Palette.ink2)
                    }
                    TextEditor(text: $input)
                        .rankFont(.body).scrollContentBackground(.hidden)
                        .padding(Spacing.sp2).frame(minHeight: Spacing.sp8 * 2)
                        .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md))
                        .overlay(RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Palette.line))
                        .accessibilityLabel("List text")
                        .accessibilityIdentifier("pasteInput")
                    ForEach(Array(parsed.items.enumerated()), id: \.offset) { _, item in
                        HStack(spacing: Spacing.sp2) {
                            if let emoji = item.emoji { Text(verbatim: emoji).accessibilityHidden(true) }
                            Text(verbatim: item.name).rankFont(.body)
                        }
                    }
                }.padding(Spacing.sp4).frame(maxWidth: 520).frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(ArenaBackground())
            .navigationTitle("Paste a list").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .safeAreaInset(edge: .bottom) {
                Button("Add items") {
                    onAdd(parsed.items); dismiss()
                }.buttonStyle(RankButtonStyle()).disabled(parsed.items.isEmpty)
                    .accessibilityIdentifier("confirmPaste")
                    .padding(Spacing.sp4).background(Palette.bg)
            }
        }
        .presentationDragIndicator(.visible)
    }
}
