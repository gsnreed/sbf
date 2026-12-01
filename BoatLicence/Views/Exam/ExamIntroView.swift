import SwiftUI

/// Start page of the exam simulation: the exam papers for the chosen licence and the history.
struct ExamIntroView: View {
    @Environment(AppModel.self) private var model
    /// Paper the user wants to start while an interrupted exam exists (asks first).
    @State private var replacing: ExamPaper? = nil

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if let saved = model.progress.savedExam {
                    ExamResumeCard(saved: saved)
                }

                licenceCard

                switch model.examOutcome {
                case .conversionOnly:
                    EmptyStateView(
                        title: "Keine Prüfung erforderlich",
                        message: "Mit deinem vorhandenen Führerschein wird der angestrebte umgeschrieben (Umschreibung bei der DSV-Zentrale).",
                        systemImage: "checkmark.seal.fill"
                    )
                    .nauticalCard()
                case .exam:
                    ForEach(model.examPapers) { paper in
                        ExamPaperCard(paper: paper) {
                            if model.progress.savedExam != nil {
                                replacing = paper
                            } else {
                                model.startExam(paper)
                            }
                        }
                    }
                    Text("Wie in der echten Prüfung gibt es während der Simulation keine Rückmeldung. Du kannst Antworten bis zur Abgabe ändern. Jede richtige Antwort zählt einen Punkt; ein Teil ist bestanden, wenn die Mindestpunktzahl erreicht ist. Mit der Uhr oben rechts kannst du pausieren; eine unterbrochene Simulation bleibt gespeichert. Deine Antworten fließen nach der Abgabe in die Lernfächer ein.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if !model.progress.examResults.isEmpty {
                    ExamTrendSection(results: model.progress.examResults)

                    VStack(spacing: 12) {
                        SectionHeader(title: "Letzte Simulationen", systemImage: "clock.arrow.circlepath")
                        VStack(spacing: 0) {
                            ForEach(Array(model.progress.examResults.prefix(10).enumerated()), id: \.element.id) { index, result in
                                ExamHistoryRow(result: result)
                                if index < min(model.progress.examResults.count, 10) - 1 {
                                    Divider()
                                }
                            }
                        }
                        .nauticalCard(padding: 14)
                    }
                }
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Prüfungssimulation")
        .confirmationDialog(
            "Neue Simulation starten?",
            isPresented: Binding(get: { replacing != nil }, set: { if !$0 { replacing = nil } }),
            titleVisibility: .visible,
            presenting: replacing
        ) { paper in
            Button("Neu starten", role: .destructive) {
                model.startExam(paper)
                replacing = nil
            }
            Button("Abbrechen", role: .cancel) { replacing = nil }
        } message: { _ in
            Text("Die unterbrochene Simulation wird dabei verworfen und nicht gewertet.")
        }
    }

    private var licenceCard: some View {
        NavigationLink(value: HomeRoute.settings) {
            HStack(spacing: 12) {
                Image(systemName: "sailboat.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 40, height: 40)
                    .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ziel: \(model.licence.target.title)")
                        .font(.headline)
                        .foregroundStyle(Theme.primaryText)
                    Text("Vorhanden: \(model.licence.owned.title)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer()
                Text("Ändern")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
            .nauticalCard(padding: 14)
        }
        .buttonStyle(PressableCardStyle())
    }
}

private struct ExamPaperCard: View {
    let paper: ExamPaper
    let start: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(paper.title, systemImage: "doc.text.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.primaryText)
                Spacer()
                Label("\(paper.minutes) Min.", systemImage: "clock")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Theme.secondaryText)
            }

            VStack(spacing: 10) {
                ForEach(paper.parts) { part in
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(part.title)
                                .font(.subheadline)
                                .foregroundStyle(part.isInApp ? Theme.primaryText : Theme.secondaryText)
                            Text(note(for: part))
                                .font(.caption)
                                .foregroundStyle(Theme.secondaryText)
                        }
                        Spacer(minLength: 8)
                        Text("\(part.count)")
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(part.isInApp ? Theme.primaryText : Theme.secondaryText)
                    }
                }
            }

            Button(action: start) {
                Label("Simulation starten · \(paper.simulatedQuestionCount) Fragen", systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(paper.simulatedQuestionCount == 0)
        }
        .nauticalCard()
    }

    private func note(for part: ExamPart) -> String {
        if !part.isInApp { return "Kartenaufgabe – nicht in der Simulation" }
        if let mark = part.passMark { return "Bestanden ab \(mark) richtigen Antworten" }
        return "Keine Bestehensgrenze hinterlegt"
    }
}

private struct ExamHistoryRow: View {
    let result: ExamResult

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(result.paperTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.primaryText)
                Text("\(result.licenceTitle) · \(result.date.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
            Spacer()
            Text("\(result.correct)/\(result.total)")
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(tint)
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }

    private var icon: String {
        switch result.passed {
        case .some(true): return "checkmark.seal.fill"
        case .some(false): return "xmark.circle.fill"
        case .none: return "doc.text.fill"
        }
    }

    private var tint: Color {
        switch result.passed {
        case .some(true): return Theme.correct
        case .some(false): return Theme.wrong
        case .none: return Theme.accent
        }
    }
}

#Preview {
    NavigationStack {
        ExamIntroView()
    }
    .environment(AppModel.preview())
}
