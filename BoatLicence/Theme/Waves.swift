import SwiftUI

/// A filled sine wave; the top edge is the wave, the bottom edge is flat.
struct WaveShape: Shape {
    var phase: Double
    var amplitude: CGFloat = 6
    var frequency: Double = 1.4

    var animatableData: Double {
        get { phase }
        set { phase = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let baseline = rect.minY + amplitude
        let width = max(rect.width, 1)
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: baseline))

        var x: CGFloat = 0
        while x <= width {
            let relative = Double(x / width)
            let y = baseline + amplitude * CGFloat(sin(relative * frequency * 2 * .pi + phase))
            path.addLine(to: CGPoint(x: rect.minX + x, y: y))
            x += 3
        }

        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// Two layered, slowly drifting waves. Static when Reduce Motion is on.
struct AnimatedWaves: View {
    var color: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: Double = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            WaveShape(phase: phase + .pi / 2, amplitude: 7, frequency: 1.1)
                .fill(color.opacity(0.35))
            WaveShape(phase: phase, amplitude: 6, frequency: 1.6)
                .fill(color)
                .padding(.top, 8)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.linear(duration: 9).repeatForever(autoreverses: false)) {
                phase = 2 * .pi
            }
        }
        .accessibilityHidden(true)
    }
}
