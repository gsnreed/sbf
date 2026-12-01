import SwiftUI

/// Offers to continue an interrupted exam simulation (home screen and exam page).
struct ExamResumeCard: View {
    let saved: SavedExam
    @Environment(AppModel.self) private var model
    @State private var confirmDiscard = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "pause.circle.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(Theme.accentGradient)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Prüfung fortsetzen")
                        .font(.headline)
                        .foregroundStyle(Theme.primaryText)
                    Text("\(saved.paper.title) · \(saved.answeredCount) von \(saved.items.count) beantwortet")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 4)

                Button {
                    confirmDiscard = true
                } label: {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Theme.secondaryText)
                        .frame(width: 28, height: 28)
                }
                .accessibilityLabel("Unterbrochene Prüfung verwerfen")
            }

            HStack {
                Label("Restzeit \(ExamScreen.clock(saved.remainingSeconds))", systemImage: "clock")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Theme.secondaryText)
                Spacer()
                Button {
                    model.resumeSavedExam()
                } label: {
                    Label("Fortsetzen", systemImage: "play.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Theme.accentGradient, in: Capsule())
                }
            }
        }
        .nauticalCard(padding: 14)
        .accessibilityElement(children: .contain)
        .confirmationDialog("Unterbrochene Prüfung verwerfen?", isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button("Verwerfen", role: .destructive) {
                withAnimation { model.discardSavedExam() }
            }
            Button("Behalten", role: .cancel) {}
        } message: {
            Text("Die Simulation wird nicht gewertet; deine Antworten darin gehen verloren.")
        }
    }
}
