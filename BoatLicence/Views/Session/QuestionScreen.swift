import SwiftUI

struct QuestionScreen: View {
    let session: LearningSession
    @Environment(AppModel.self) private var model
    @State private var showExitDialog = false
    @State private var showCelebration = false

    var body: some View {
        VStack(spacing: 0) {
            topBar

            if let question = session.currentQuestion {
                ScrollView {
                    QuestionContent(
                        question: question,
                        answer: session.currentAnswer,
                        currentBin: model.progress.bin(for: question.id),
                        answerOrder: session.answerOrder(for: question),
                        onSelect: { index in
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                _ = session.selectAnswer(index)
                            }
                        }
                    )
                    .padding(16)
                }
                .scrollBounceBehavior(.basedOnSize)
                .id(question.id)
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                ))

                bottomBar
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .animation(.easeInOut(duration: 0.3), value: session.currentIndex)
        .overlay {
            if showCelebration {
                MasteredCelebrationView()
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
        .sensoryFeedback(trigger: session.answeredCount) { _, _ in
            guard let last = session.lastAnswer else { return nil }
            return last.wasCorrect ? .success : .error
        }
        .onChange(of: session.celebrationQuestionID) { _, newValue in
            guard newValue != nil else { return }
            celebrate()
        }
        .confirmationDialog("Lernrunde verlassen?", isPresented: $showExitDialog, titleVisibility: .visible) {
            Button("Verlassen – später fortsetzen") {
                model.closeSession()
            }
            if session.answeredCount > 0 {
                Button("Runde beenden & Auswertung zeigen") {
                    session.finish()
                }
            }
            Button("Weiter üben", role: .cancel) {}
        } message: {
            Text("Deine Antworten sind bereits gespeichert. Du kannst die Lernrunde auf dem Startbildschirm fortsetzen.")
        }
    }

    // MARK: Bars

    private var topBar: some View {
        VStack(spacing: 10) {
            HStack {
                Button {
                    if session.answeredCount == 0 {
                        // Nothing done yet – don't leave an empty session to resume.
                        if session.currentIndex == 0 {
                            model.discardSavedSession()
                        }
                        model.closeSession()
                    } else {
                        showExitDialog = true
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .foregroundStyle(Theme.primaryText)
                        .frame(width: 40, height: 40)
                        .background(Theme.card, in: Circle())
                        .overlay(Circle().strokeBorder(Theme.cardBorder))
                }
                .accessibilityLabel("Lernrunde verlassen")

                Spacer()

                VStack(spacing: 1) {
                    Text(session.mode.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.secondaryText)
                        .lineLimit(1)
                    Text("\(session.position) / \(session.count)")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(Theme.primaryText)
                        .contentTransition(.numericText())
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Frage \(session.position) von \(session.count)")

                Spacer()

                bookmarkButton
            }

            CapsuleProgressBar(value: session.progressFraction, tint: Theme.turquoise)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    @ViewBuilder
    private var bookmarkButton: some View {
        if let question = session.currentQuestion {
            let isBookmarked = model.progress.isBookmarked(question.id)
            Button {
                withAnimation(.spring(response: 0.3)) {
                    model.progress.toggleBookmark(question.id)
                }
            } label: {
                Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                    .font(.headline)
                    .foregroundStyle(isBookmarked ? Theme.sandAccent : Theme.primaryText)
                    .frame(width: 40, height: 40)
                    .background(Theme.card, in: Circle())
                    .overlay(Circle().strokeBorder(Theme.cardBorder))
                    .symbolEffect(.bounce, value: isBookmarked)
            }
            .accessibilityLabel(isBookmarked ? "Von der Merkliste entfernen" : "Frage merken")
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 12) {
            Button {
                session.goBack()
            } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(!session.canGoBack)
            .accessibilityLabel("Vorherige Frage")

            if session.isCurrentAnswered {
                Button {
                    session.goToNext()
                } label: {
                    Label(
                        session.isLastQuestion ? "Beenden" : "Nächste Frage",
                        systemImage: session.isLastQuestion ? "flag.checkered" : "arrow.right"
                    )
                }
                .buttonStyle(PrimaryButtonStyle())
            } else {
                Button {
                    session.goToNext()
                } label: {
                    Text(session.isLastQuestion ? "Überspringen & beenden" : "Überspringen")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Theme.background.shadow(.drop(color: Theme.shadow, radius: 8, y: -2)))
    }

    private func celebrate() {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) {
            showCelebration = true
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            withAnimation(.easeOut(duration: 0.3)) {
                showCelebration = false
            }
            session.clearCelebration()
        }
    }
}

// MARK: - Question content

struct QuestionContent: View {
    let question: Question
    let answer: SessionAnswer?
    let currentBin: LearningBin
    /// Indices into `question.answers` in display order (shuffled per session).
    let answerOrder: [Int]
    /// Called with the index into `question.answers`, not the display position.
    let onSelect: (Int) -> Void

    private static let letters = ["A", "B", "C", "D", "E", "F", "G", "H"]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Chip(text: "Nr. \(question.number)", systemImage: "number")
                Chip(text: Question.shortTopicName(question.topic), systemImage: Theme.icon(forTopic: question.topic), tint: Theme.ocean)
                Spacer(minLength: 0)
                BinBadge(bin: currentBin)
            }

            Text(question.question)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.primaryText)
                .fixedSize(horizontal: false, vertical: true)

            if let image = question.image {
                QuestionImageView(name: image)
            }

            VStack(spacing: 10) {
                ForEach(Array(answerOrder.enumerated()), id: \.element) { position, index in
                    AnswerButton(
                        letter: position < Self.letters.count ? Self.letters[position] : "\(position + 1)",
                        text: question.answers[index],
                        state: state(for: index)
                    ) {
                        onSelect(index)
                    }
                }
            }
            .allowsHitTesting(answer == nil)

            // Feedback card ("Richtig!" / "Leider falsch" and the bin change) switched off for now;
            // the answer buttons still show right and wrong. Remove the comment to bring it back.
            // Note: it also shows `question.explanation`, should explanations be added later.
            // if let answer {
            //     FeedbackCard(answer: answer, explanation: question.explanation)
            //         .transition(.move(edge: .bottom).combined(with: .opacity))
            // }

            SourceFootnote(question: question)
        }
    }

    private func state(for index: Int) -> AnswerButton.AnswerState {
        guard let answer else { return .idle }
        if index == question.correctAnswer {
            return .correct(wasSelected: answer.selectedIndex == index)
        }
        if index == answer.selectedIndex {
            return .incorrect
        }
        return .dimmed
    }
}

struct AnswerButton: View {
    enum AnswerState: Equatable {
        case idle
        case correct(wasSelected: Bool)
        case incorrect
        case dimmed
    }

    let letter: String
    let text: String
    let state: AnswerState
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 12) {
                Text(letter)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(letterForeground)
                    .frame(width: 32, height: 32)
                    .background(letterBackground, in: Circle())

                Text(text)
                    .font(.body)
                    .foregroundStyle(Theme.primaryText)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)

                if let icon = statusIcon {
                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundStyle(tint)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: borderWidth)
            )
            .opacity(state == .dimmed ? 0.55 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityLabel("Antwort \(letter): \(text)")
        .accessibilityValue(accessibilityValue)
    }

    private var tint: Color {
        switch state {
        case .correct: return Theme.correct
        case .incorrect: return Theme.wrong
        case .idle, .dimmed: return Theme.accent
        }
    }

    private var statusIcon: String? {
        switch state {
        case .correct: return "checkmark.circle.fill"
        case .incorrect: return "xmark.circle.fill"
        case .idle, .dimmed: return nil
        }
    }

    private var background: Color {
        switch state {
        case .correct: return Theme.correct.opacity(0.14)
        case .incorrect: return Theme.wrong.opacity(0.14)
        case .idle, .dimmed: return Theme.card
        }
    }

    private var borderColor: Color {
        switch state {
        case .correct: return Theme.correct
        case .incorrect: return Theme.wrong
        case .idle, .dimmed: return Theme.cardBorder
        }
    }

    private var borderWidth: CGFloat {
        switch state {
        case .correct, .incorrect: return 2
        case .idle, .dimmed: return 1
        }
    }

    private var letterForeground: Color {
        switch state {
        case .correct, .incorrect: return .white
        case .idle, .dimmed: return Theme.accent
        }
    }

    private var letterBackground: Color {
        switch state {
        case .correct: return Theme.correct
        case .incorrect: return Theme.wrong
        case .idle, .dimmed: return Theme.accent.opacity(0.12)
        }
    }

    private var accessibilityValue: String {
        switch state {
        case .idle: return ""
        case .correct(let wasSelected): return wasSelected ? "Deine Antwort, richtig" : "Richtige Antwort"
        case .incorrect: return "Deine Antwort, falsch"
        case .dimmed: return ""
        }
    }
}

struct FeedbackCard: View {
    let answer: SessionAnswer
    let explanation: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: answer.wasCorrect ? "checkmark.circle.fill" : "xmark.octagon.fill")
                    .font(.title2)
                    .foregroundStyle(answer.wasCorrect ? Theme.correct : Theme.wrong)
                VStack(alignment: .leading, spacing: 2) {
                    Text(answer.wasCorrect ? "Richtig!" : "Leider falsch")
                        .font(.headline)
                        .foregroundStyle(Theme.primaryText)
                    Text(binChangeText)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }
            }

            if let explanation {
                Divider()
                Label {
                    Text(explanation)
                        .font(.subheadline)
                        .foregroundStyle(Theme.primaryText)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(Theme.accent)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .nauticalCard()
        .accessibilityElement(children: .combine)
    }

    private var binChangeText: String {
        if answer.previousBin == answer.newBin {
            return answer.newBin == .mastered ? "Weiterhin gemeistert – sehr gut!" : "Bleibt in „\(answer.newBin.title)“."
        }
        if answer.reachedMastery {
            return "Gemeistert! Dreimal hintereinander richtig."
        }
        return "Von „\(answer.previousBin.title)“ nach „\(answer.newBin.title)“ verschoben."
    }
}

/// "Quelle: Fragenkatalog Binnen, www.elwis.de" below a question; opens the catalogue on ELWIS.
struct SourceFootnote: View {
    let question: Question

    var body: some View {
        let catalogue = CatalogueSource.catalogue(for: question)
        Link(destination: catalogue.url) {
            Label("Quelle: \(catalogue.title), \(CatalogueSource.name)", systemImage: "arrow.up.right.square")
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityHint("Öffnet den amtlichen Fragenkatalog auf ELWIS")
    }
}
