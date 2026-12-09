import SwiftUI

/// A bounded, deterministic visual effect using palette colors only.
struct ConfettiBurst: View {
    let count: Int
    let duration: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dispersed = false

    var body: some View {
        if !reduceMotion {
            GeometryReader { proxy in
                ZStack {
                    ForEach(0..<count, id: \.self) { index in
                        let x = CGFloat((index * 73 + 17) % 101) / 100
                        let y = CGFloat((index * 47 + 11) % 101) / 100
                        RoundedRectangle(cornerRadius: 2)
                            .fill([Palette.gold, Palette.red, Palette.blue][index % 3])
                            .frame(width: 5, height: 10)
                            .rotationEffect(.degrees(dispersed ? Double(index * 37 % 360) : 0))
                            .position(x: dispersed ? x * proxy.size.width : proxy.size.width / 2,
                                      y: dispersed ? y * proxy.size.height : proxy.size.height / 5)
                            .opacity(dispersed ? 0 : 1)
                    }
                }.onAppear {
                    withAnimation(.easeOut(duration: duration)) { dispersed = true }
                }
            }.allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}
