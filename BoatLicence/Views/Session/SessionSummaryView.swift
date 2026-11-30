import SwiftUI

struct SessionSummaryView: View {
    let session: LearningSession
    @Environment(AppModel.self) private var model

    var body: some View {
        let summary = session.summary

        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Image(systemName: "flag.checkered.2.crossed")
                        .font(.system(size: 40, weight: .semibold))
                        .foregroundStyle(Theme.accentGradient)
                    Text("Runde geschafft!")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(Theme.primaryText)
                    Text(session.mode.title)
                        .font(.headline)
                        .foregroundStyle(Theme.secondaryText)
                }
                .padding(.top, 32)

                if summary.answered == 0 {
                    EmptyStateView(
                        title: "Keine Fragen beantwortet",
                        message: "Du hast in dieser Runde alle Fragen übersprungen. Versuch es einfach noch einmal.",
                        systemImage: "water.waves"
                    )
                    .nauticalCard()
                } else {
                    resultRing(summary)
                    tiles(summary)

                    if summary.newlyMastered > 0 {
                        HStack(spacing: 12) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.title)
                                .foregroundStyle(LearningBin.mastered.color)
                            Text("\(summary.newlyMastered) \(summary.newlyMastered == 1 ? "Frage" : "Fragen") neu gemeistert")
                                .font(.headline)
                                .foregroundStyle(Theme.primaryText)
                            Spacer()
                        }
                        .nauticalCard()
                    }
                }

                VStack(spacing: 12) {
                    if !summary.incorrectQuestionIDs.isEmpty {
                        Button {
                            model.startSession(.review(summary.incorrectQuestionIDs))
                        } label: {
                            Label("\(summary.incorrectQuestionIDs.count) Fehler wiederholen", systemImage: "arrow.counterclockwise")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }

                    Button {
                        model.closeSession()
                    } label: {
                        Text("Zur Startseite")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
    }

    private func resultRing(_ summary: SessionSummary) -> some View {
        ZStack {
            ProgressRing(
                progress: summary.accuracy ?? 0,
                lineWidth: 14,
                tint: Theme.correct,
                track: Theme.cardBorder
            )
            VStack(spacing: 0) {
                Text((summary.accuracy ?? 0).percentText)
                    .font(.largeTitle.weight(.bold).monospacedDigit())
                    .foregroundStyle(Theme.primaryText)
                Text("richtig")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .frame(width: 170, height: 170)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\((summary.accuracy ?? 0).percentText) richtig")
    }

    private func tiles(_ summary: SessionSummary) -> some View {
        HStack(spacing: 12) {
            SummaryTile(value: summary.answered, label: "Beantwortet", tint: Theme.accent)
            SummaryTile(value: summary.correct, label: "Richtig", tint: Theme.correct)
            SummaryTile(value: summary.incorrect, label: "Falsch", tint: Theme.wrong)
            if summary.skipped > 0 {
                SummaryTile(value: summary.skipped, label: "Übersprungen", tint: Theme.secondaryText)
            }
        }
    }
}

private struct SummaryTile: View {
    let value: Int
    let label: String
    let tint: Color

    var body: some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.title2.weight(.bold).monospacedDigit())
                .foregroundStyle(tint)
            Text(label)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .nauticalCard(padding: 12)
        .accessibilityElement(children: .combine)
    }
}
