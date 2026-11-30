import SwiftUI

/// A tappable card for one learning bin. Tapping starts a session with the bin's questions.
struct BinCard: View {
    let bin: LearningBin
    let count: Int
    let total: Int
    let action: () -> Void

    private var fraction: Double { total > 0 ? Double(count) / Double(total) : 0 }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                HStack(spacing: 14) {
                    Image(systemName: bin.systemImage)
                        .font(.title2)
                        .foregroundStyle(bin.color)
                        .frame(width: 44, height: 44)
                        .background(bin.color.opacity(0.13), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(bin.title)
                            .font(.headline)
                            .foregroundStyle(Theme.primaryText)
                        Text(bin.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondaryText)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 0) {
                        Text("\(count)")
                            .font(.title2.weight(.bold).monospacedDigit())
                            .foregroundStyle(Theme.primaryText)
                            .contentTransition(.numericText())
                        Text(count == 1 ? "Frage" : "Fragen")
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                    }

                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.secondaryText.opacity(count > 0 ? 1 : 0.4))
                }

                CapsuleProgressBar(value: fraction, tint: bin.color)
            }
            .nauticalCard(padding: 14)
            .opacity(count > 0 ? 1 : 0.75)
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(bin.title), \(count) von \(total) Fragen")
        .accessibilityHint(count > 0 ? "Startet eine Lernrunde mit diesen Fragen" : "Dieses Fach ist leer")
        .accessibilityAddTraits(.isButton)
    }
}

struct ModeTile: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: systemImage)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(tint.gradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Theme.primaryText)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
        .nauticalCard(padding: 14)
        .accessibilityElement(children: .combine)
    }
}

/// Offers to continue an interrupted session.
struct ResumeCard: View {
    let saved: SavedSession
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "arrow.uturn.forward.circle.fill")
                .font(.system(size: 34))
                .foregroundStyle(Theme.accentGradient)

            VStack(alignment: .leading, spacing: 2) {
                Text("Weitermachen, wo du aufgehört hast")
                    .font(.headline)
                    .foregroundStyle(Theme.primaryText)
                Text("\(saved.mode.title) · \(saved.answeredCount) von \(saved.questionIDs.count) beantwortet")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Button {
                model.resumeSavedSession()
            } label: {
                Text("Fortsetzen")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Theme.accentGradient, in: Capsule())
            }

            Button {
                withAnimation { model.discardSavedSession() }
            } label: {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Theme.secondaryText)
                    .frame(width: 28, height: 28)
            }
            .accessibilityLabel("Gespeicherte Lernrunde verwerfen")
        }
        .nauticalCard(padding: 14)
    }
}
