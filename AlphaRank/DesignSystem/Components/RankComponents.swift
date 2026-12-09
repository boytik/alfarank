import SwiftUI

enum RankButtonKind { case primary, secondary, ghost }
struct RankButtonStyle: ButtonStyle {
    var kind: RankButtonKind = .primary
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .rankFont(.h3)
            .textCase(.uppercase)
            .foregroundStyle(kind == .primary ? Palette.onAccent : kind == .ghost ? Palette.redText : Palette.ink)
            .padding(.horizontal, Spacing.sp4)
            .padding(.vertical, Spacing.sp3)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background {
                if kind == .primary { CutCorner().fill(Palette.red) }
                else if kind == .secondary { RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Palette.lineStrong, lineWidth: 1.5) }
            }
            .contentShape(Rectangle())
            .opacity(enabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(Motion.easeOut(Motion.fast), value: configuration.isPressed)
    }
}
struct RankCard<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @ViewBuilder var content: Content
    var body: some View {
        content.padding(Spacing.sp4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: Radius.md))
            .overlay(RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Palette.line, lineWidth: scheme == .dark ? 1 : 0))
            .shadow(color: scheme == .dark ? .clear : Palette.ink.opacity(0.08), radius: Spacing.sp2, y: Spacing.sp1)
    }
}
struct RankSheet<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView { content.padding(Spacing.sp4).frame(maxWidth: 520) }
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(22)
            .background(Palette.surface)
    }
}
struct RankDialog: ViewModifier {
    let title: LocalizedStringKey
    @Binding var isPresented: Bool
    let confirm: LocalizedStringKey
    let action: () -> Void
    func body(content: Content) -> some View {
        content.alert(title, isPresented: $isPresented) {
            Button(confirm, action: action)
            Button("Cancel", role: .cancel) {}
        }
    }
}
struct RankToast: View {
    let title: LocalizedStringKey
    var actionTitle: LocalizedStringKey?
    var action: (() -> Void)?
    var dismiss: () -> Void
    var body: some View {
        HStack(spacing: Spacing.sp3) {
            Text(title).rankFont(.small)
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle, action: action).frame(minHeight: 44)
            }
        }
        .padding(Spacing.sp3)
        .foregroundStyle(Palette.surface)
        .background(Palette.ink, in: RoundedRectangle(cornerRadius: Radius.md))
        .task {
            do { try await Task.sleep(for: .seconds(5)); dismiss() } catch {}
        }
    }
}
struct RankProgress: View {
    let completed: Int
    let total: Int
    var body: some View {
        HStack {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.surface2)
                    Capsule().fill(Palette.red).frame(width: geometry.size.width * fraction)
                }
            }.frame(height: Spacing.sp2)
            Text(verbatim: "\(completed)/\(total)").rankFont(.micro).monospacedDigit()
        }.accessibilityElement(children: .ignore)
            .accessibilityLabel("Progress")
            .accessibilityValue(Text(fraction, format: .percent))
    }
    private var fraction: Double { total > 0 ? min(1, max(0, Double(completed) / Double(total))) : 0 }
}
enum Tier: String, CaseIterable { case s = "S", a = "A", b = "B", c = "C"
    var color: Color {
        switch self { case .s: Palette.gold; case .a: Palette.red; case .b: Palette.blue; case .c: Palette.slate }
    }
}
struct TierBadge: View {
    let tier: Tier
    var body: some View {
        Text(verbatim: tier.rawValue).rankFont(.micro)
            .padding(.horizontal, Spacing.sp3).padding(.vertical, Spacing.sp2)
            .foregroundStyle(tier == .s ? Palette.onGold : Palette.onAccent)
            .background(tier.color, in: Capsule())
    }
}
struct Podium: View {
    let names: [String]
    @Environment(\.dynamicTypeSize) private var dynamicType
    var body: some View {
        if dynamicType.isAccessibilitySize {
            VStack { ForEach(names.indices.prefix(3), id: \.self) { place($0, height: Spacing.sp7) } }
        } else {
            HStack(alignment: .bottom, spacing: Spacing.sp2) {
                ForEach([1, 0, 2].filter { names.indices.contains($0) }, id: \.self) { index in
                    place(index, height: [83.2, 64, 51.2][index])
                }
            }
        }
    }
    private func place(_ index: Int, height: CGFloat) -> some View {
        VStack(spacing: Spacing.sp2) {
            if index == 0 { Image(systemName: "crown.fill").foregroundStyle(Palette.gold).accessibilityHidden(true) }
            Text(verbatim: names[index]).rankFont(.small).multilineTextAlignment(.center)
            Text((index + 1).formatted()).rankFont(.h2).monospacedDigit()
                .foregroundStyle(index == 0 ? Palette.onGold : Palette.onAccent)
                .frame(maxWidth: .infinity, minHeight: height)
                .background(index == 0 ? Palette.gold : index == 1 ? Palette.blue : Palette.red, in: RoundedRectangle(cornerRadius: Radius.sm))
        }.accessibilityElement(children: .combine)
    }
}
struct RankEmptyState: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    let actionTitle: LocalizedStringKey
    let action: () -> Void
    var body: some View {
        VStack(spacing: Spacing.sp4) {
            Image(systemName: "trophy.fill").rankFont(.display).foregroundStyle(Palette.gold).accessibilityHidden(true)
            Text(title).rankFont(.h1)
            Text(message).rankFont(.body).foregroundStyle(Palette.ink2)
            Button(actionTitle, action: action).buttonStyle(RankButtonStyle())
        }.multilineTextAlignment(.center).padding(Spacing.sp4)
    }
}
struct RecoveryView: View {
    let title: LocalizedStringKey
    let retry: () -> Void
    var body: some View {
        VStack(spacing: Spacing.sp4) {
            Image(systemName: "exclamationmark.triangle").rankFont(.display).foregroundStyle(Palette.redText).accessibilityHidden(true)
            Text(title).rankFont(.h2)
            Button("Retry", action: retry).buttonStyle(RankButtonStyle())
        }.padding(Spacing.sp4).background(ArenaBackground())
    }
}
