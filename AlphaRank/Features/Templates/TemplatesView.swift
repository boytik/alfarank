import SwiftUI

struct TemplatesView: View {
    let store: AppStore
    let onUse: (ID) -> Void
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicType
    @State private var category: CategoryId?
    @State private var search = ""
    @State private var busy = false

    private var templates: [RankTemplate] {
        rankTemplates.filter { template in
            (category == nil || template.category == category) &&
                (search.isEmpty || template.title.localizedCaseInsensitiveContains(search) ||
                 template.items.contains { $0.name.localizedCaseInsensitiveContains(search) })
        }
    }
    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.sp4) {
                HStack(spacing: Spacing.sp2) {
                    Image(systemName: "magnifyingglass").foregroundStyle(Palette.ink2).accessibilityHidden(true)
                    TextField("Search", text: $search).rankFont(.body)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .accessibilityIdentifier("templateSearch")
                    if !search.isEmpty {
                        Button { search = "" } label: {
                            Image(systemName: "xmark.circle.fill").frame(width: 44, height: 44)
                        }.accessibilityLabel("Clear search")
                    }
                }.padding(.horizontal, Spacing.sp3).frame(minHeight: 44)
                    .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.sm))
                ScrollView(.horizontal) {
                    HStack(spacing: Spacing.sp2) {
                        chip(nil, title: "All")
                        ForEach(CategoryId.allCases.filter { category in rankTemplates.contains { $0.category == category } }, id: \.self) { category in
                            chip(category, title: category.title)
                        }
                    }
                }.scrollIndicators(.hidden)
                if templates.isEmpty {
                    RankEmptyState(title: "Nothing found", message: "Try a different search.", actionTitle: "Clear search") {
                        search = ""; category = nil
                    }
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.sp3, alignment: .top), count: dynamicType.isAccessibilitySize ? 1 : 2), spacing: Spacing.sp3) {
                        ForEach(templates) { template in
                            RankCard {
                                VStack(alignment: .leading, spacing: Spacing.sp3) {
                                    Text(verbatim: template.emoji).rankFont(.display).accessibilityHidden(true)
                                    Text(verbatim: template.title).rankFont(.h2).fixedSize(horizontal: false, vertical: true)
                                    Text(verbatim: RankCopy.estimate(items: template.items.count, duels: template.estimatedDuels, locale: locale))
                                        .rankFont(.small).foregroundStyle(Palette.ink2)
                                    Button("Use template") { use(template) }
                                        .buttonStyle(RankButtonStyle(kind: .secondary))
                                        .accessibilityIdentifier("useTemplate-" + template.id)
                                }
                            }
                        }
                    }
                }
            }.padding(Spacing.sp4).frame(maxWidth: 520).frame(maxWidth: .infinity)
        }
        .background(ArenaBackground()).navigationTitle("Templates")
        .scrollDismissesKeyboard(.interactively)
        .disabled(busy)
    }
    private func chip(_ value: CategoryId?, title: LocalizedStringKey) -> some View {
        Button { category = value } label: {
            Text(title).rankFont(.small).padding(.horizontal, Spacing.sp3).frame(minHeight: 44)
                .background(category == value ? Palette.surface2 : Palette.surface, in: Capsule())
                .overlay(Capsule().strokeBorder(category == value ? Palette.red : Palette.line))
        }.buttonStyle(.plain).accessibilityAddTraits(category == value ? .isSelected : [])
    }
    private func use(_ template: RankTemplate) {
        busy = true
        Task {
            if let id = await store.createTemplateDraft(template) { onUse(id) }
            busy = false
        }
    }
}
