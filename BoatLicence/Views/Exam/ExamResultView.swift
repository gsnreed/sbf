import SwiftUI

/// Result of a handed-in exam simulation: verdict, points per part and a review of all questions.
struct ExamResultView: View {
    let exam: ExamSession
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            if let result = exam.result {
                VStack(spacing: 22) {
                    verdict(result)
                    partsCard(result)
                    // Buttons above the review, so they are reachable without scrolling past every question.
                    buttons
                    reviewSection
                }
                .padding(16)
                .padding(.bottom, 24)
            }
        }
        .background(Theme.background.ignoresSafeArea())
    }

    // MARK: Verdict

    private func verdict(_ result: ExamResult) -> some View {
        let (title, icon, tint): (String, String, Color) = {
            switch result.passed {
            case .some(true): return ("Bestanden", "checkmark.seal.fill", Theme.correct)
            case .some(false): return ("Nicht bestanden", "xmark.circle.fill", Theme.wrong)
            case .none: return ("Ergebnis", "doc.text.fill", Theme.accent)
            }
        }()
        return VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 56, weight: .semibold))
                .foregroundStyle(tint)
            Text(title)
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.primaryText)
            Text("\(result.paperTitle) · \(result.correct) von \(result.total) Punkten")
                .font(.headline)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
            if !result.notSimulated.isEmpty {
                Text("Nicht simuliert: \(result.notSimulated.joined(separator: ", ")). Das Ergebnis gilt nur für die simulierten Teile.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.top, 24)
        .accessibilityElement(children: .combine)
    }

    // MARK: Parts

    private func partsCard(_ result: ExamResult) -> some View {
        VStack(spacing: 12) {
            ForEach(result.parts) { part in
                HStack(spacing: 10) {
                    Image(systemName: part.passed == true ? "checkmark.circle.fill" : part.passed == false ? "xmark.circle.fill" : "minus.circle")
                        .foregroundStyle(part.passed == true ? Theme.correct : part.passed == false ? Theme.wrong : Theme.secondaryText)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(part.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.primaryText)
                        Text(part.passMark.map { "Bestanden ab \($0)" } ?? "Keine Bestehensgrenze hinterlegt")
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                    }
                    Spacer()
                    Text("\(part.correct) / \(part.total)")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(Theme.primaryText)
                }
                .accessibilityElement(children: .combine)
            }
            Divider()
            HStack {
                Label("Benötigte Zeit", systemImage: "clock")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                Spacer()
                Text("\(ExamScreen.clock(TimeInterval(result.secondsUsed))) von \(ExamScreen.clock(TimeInterval(result.timeLimitSeconds)))")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .nauticalCard()
    }

    // MARK: Review

    private var reviewSection: some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Auswertung", systemImage: "list.bullet.clipboard")
            ForEach(Array(exam.items.enumerated()), id: \.element.id) { index, item in
                ExamReviewRow(position: index + 1, question: item.question, selected: exam.selections[item.id])
            }
            Text("Deine Antworten wurden in die Lernfächer übernommen; unbeantwortete Fragen nicht.")
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: Buttons

    private var buttons: some View {
        VStack(spacing: 12) {
            let missed = exam.missedQuestionIDs
            if !missed.isEmpty {
                Button {
                    model.closeExam()
                    // Present the learning session after the exam screen has been dismissed.
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 600_000_000)
                        model.startSession(.review(missed))
                    }
                } label: {
                    Label("\(missed.count) Fehler wiederholen", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            Button {
                model.closeExam()
            } label: {
                Text("Fertig").frame(maxWidth: .infinity)
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }
}

private struct ExamReviewRow: View {
    let position: Int
    let question: Question
    let selected: Int?

    private var isCorrect: Bool { selected == question.correctAnswer }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(isCorrect ? Theme.correct : Theme.wrong)
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(position). · Nr. \(question.number) · \(Question.shortTopicName(question.topic))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.secondaryText)
                    Text(question.question)
                        .font(.subheadline)
                        .foregroundStyle(Theme.primaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if let selected, !isCorrect {
                answerLine(label: "Deine Antwort", text: question.answers[selected], tint: Theme.wrong)
            } else if selected == nil {
                answerLine(label: "Deine Antwort", text: "nicht beantwortet", tint: Theme.wrong)
            }
            answerLine(label: isCorrect ? "Deine Antwort" : "Richtig", text: question.answers[question.correctAnswer], tint: Theme.correct)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .nauticalCard(padding: 14)
        .accessibilityElement(children: .combine)
    }

    private func answerLine(label: String, text: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Theme.primaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, 28)
    }
}
