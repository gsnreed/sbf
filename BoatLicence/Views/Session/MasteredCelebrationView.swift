import SwiftUI

/// Briefly shown when a question moves into the mastered bin.
struct MasteredCelebrationView: View {
    @State private var animate = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                ForEach(0..<8, id: \.self) { index in
                    Image(systemName: "sparkle")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Theme.sand)
                        .offset(y: animate ? -62 : -30)
                        .rotationEffect(.degrees(Double(index) * 45))
                        .opacity(animate ? 0 : 1)
                }

                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(.white, LearningBin.mastered.color)
                    .rotationEffect(.degrees(animate || reduceMotion ? 0 : -25))
                    .scaleEffect(animate || reduceMotion ? 1 : 0.4)
            }
            .frame(width: 140, height: 120)

            Text("Gemeistert!")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
            Text("Dreimal hintereinander richtig")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 24)
        .background(Theme.headerGradient, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.25), radius: 24, y: 10)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.55)) {
                animate = true
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isModal)
        .allowsHitTesting(false)
    }
}

#Preview {
    MasteredCelebrationView()
}
