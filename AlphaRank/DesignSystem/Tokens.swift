import SwiftUI

enum Palette {
    static let bg = Color("bg")
    static let surface = Color("surface")
    static let surface2 = Color("surface2")
    static let ink = Color("ink")
    static let ink2 = Color("ink2")
    static let ink3 = Color("ink3")
    static let line = Color("line")
    static let lineStrong = Color("lineStrong")
    static let red = Color("red")
    static let blue = Color("blue")
    static let gold = Color("gold")
    static let slate = Color("slate")
    static let success = Color("success")
    static let redText = Color("redText")
    static let blueText = Color("blueText")
    static let onAccent = Color("onAccent")
    static let onGold = Color("onGold")
    static let arenaGlow = Color("arenaGlow")
}
enum Spacing {
    static let sp1: CGFloat = 4, sp2: CGFloat = 8, sp3: CGFloat = 12, sp4: CGFloat = 16
    static let sp5: CGFloat = 24, sp6: CGFloat = 32, sp7: CGFloat = 48, sp8: CGFloat = 64
}
enum Radius {
    static let sm: CGFloat = 8, md: CGFloat = 14, pill: CGFloat = 999
}
enum Motion {
    static let fast = 0.15, base = 0.25, slow = 0.45
    static func easeOut(_ duration: Double) -> Animation {
        .timingCurve(0.2, 0.8, 0.2, 1, duration: duration)
    }
}
enum Theme: String, Codable, CaseIterable, Sendable {
    case system, light, dark
    var colorScheme: ColorScheme? {
        switch self { case .system: nil; case .light: .light; case .dark: .dark }
    }
    var title: LocalizedStringKey {
        switch self { case .system: "System"; case .light: "Light"; case .dark: "Dark" }
    }
}
enum Typography: CaseIterable {
    case display, h1, h2, h3, body, small, micro
    var size: CGFloat {
        switch self { case .display: 40; case .h1: 32; case .h2: 24; case .h3: 20; case .body: 16; case .small: 14; case .micro: 12 }
    }
    var style: Font.TextStyle {
        switch self { case .display: .largeTitle; case .h1: .title; case .h2: .title2; case .h3: .title3; case .body: .body; case .small: .subheadline; case .micro: .caption }
    }
    var weight: Font.Weight {
        switch self { case .display: .heavy; case .h1, .h2: .bold; case .h3: .semibold; case .micro: .medium; default: .regular }
    }
    var condensed: Bool { switch self { case .display, .h1, .h2, .h3: true; default: false } }
}
struct RankTypography: ViewModifier {
    let role: Typography
    @ScaledMetric private var size: CGFloat
    init(_ role: Typography) {
        self.role = role
        _size = ScaledMetric(wrappedValue: role.size, relativeTo: role.style)
    }
    func body(content: Content) -> some View {
        content.font(.system(size: size, weight: role.weight).width(role.condensed ? .condensed : .standard))
    }
}
extension View {
    func rankFont(_ role: Typography) -> some View { modifier(RankTypography(role)) }
}
struct CutCorner: Shape {
    var top = false
    func path(in rect: CGRect) -> Path {
        let cut = min(Spacing.sp4, rect.width, rect.height)
        return Path { p in
            p.move(to: .zero)
            if top {
                p.addLine(to: CGPoint(x:rect.maxX-cut,y:0))
                p.addLine(to: CGPoint(x:rect.maxX,y:cut))
                p.addLine(to: CGPoint(x:rect.maxX,y:rect.maxY))
            } else {
                p.addLine(to: CGPoint(x: rect.maxX, y: 0))
                p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - cut))
                p.addLine(to: CGPoint(x: rect.maxX - cut, y: rect.maxY))
            }
            p.addLine(to: CGPoint(x: 0, y: rect.maxY))
            p.closeSubpath()
        }
    }
}
struct ArenaBackground: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Group {
            if scheme == .dark {
                RadialGradient(colors: [Palette.arenaGlow, Palette.bg], center: .top, startRadius: 0, endRadius: 520)
            } else { Palette.bg }
        }.ignoresSafeArea()
    }
}
