import SwiftUI

/// Shows the running exam, or the result once the paper has been handed in.
struct ExamContainerView: View {
    let exam: ExamSession

    var body: some View {
        Group {
            if exam.isFinished {
                ExamResultView(exam: exam)
                    .transition(.opacity)
            } else {
                ExamScreen(exam: exam)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: exam.isFinished)
    }
}

/// The exam sheet: one question at a time, no feedback, timer, overview and hand-in.
struct ExamScreen: View {
    let exam: ExamSession
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var showOverview = false
    @State private var confirmSubmit = false
    @State private var confirmCancel = false

    var body: some View {
        VStack(spacing: 0) {
            topBar

            if exam.isPaused {
                ExamPausedView(exam: exam)
                    .transition(.opacity)
            } else if let item = exam.currentItem {
                ScrollView {
                    ExamQuestionView(
                        item: item,
                        partTitle: exam.part(for: item)?.title,
                        position: exam.currentIndex + 1,
                        selected: exam.selections[item.id],
                        answerOrder: exam.answerOrder(for: item.question),
                        onSelect: { index in
                            withAnimation(.easeOut(duration: 0.15)) { exam.select(index) }
                        }
                    )
                    .padding(16)
                }
                .scrollBounceBehavior(.basedOnSize)
                .id(item.id)
                .transition(.opacity)
            }

            if !exam.isPaused {
                bottomBar
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .animation(.easeInOut(duration: 0.2), value: exam.currentIndex)
        .animation(.easeInOut(duration: 0.25), value: exam.isPaused)
        .task { await watchTimeLimit() }
        // Leaving the app pauses the clock; the exam is saved and waits for "Fortsetzen".
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { exam.pause() }
        }
        .sheet(isPresented: $showOverview) {
            ExamOverviewSheet(exam: exam) {
                showOverview = false
                confirmSubmit = true
            }
            .presentationDetents([.medium, .large])
        }
        .confirmationDialog("Prüfung abgeben?", isPresented: $confirmSubmit, titleVisibility: .visible) {
            Button("Abgeben") {
                withAnimation { _ = exam.submit() }
            }
            Button("Weiter bearbeiten", role: .cancel) {}
        } message: {
            if exam.unansweredCount > 0 {
                Text("\(exam.unansweredCount) \(exam.unansweredCount == 1 ? "Frage ist" : "Fragen sind") noch nicht beantwortet und zählen als falsch.")
            } else {
                Text("Alle Fragen sind beantwortet.")
            }
        }
        .confirmationDialog("Simulation verlassen?", isPresented: $confirmCancel, titleVisibility: .visible) {
            Button("Pausieren und später fortsetzen") {
                model.closeExam()
            }
            Button("Abbrechen ohne Wertung", role: .destructive) {
                model.cancelExam()
            }
            Button("Weiter bearbeiten", role: .cancel) {}
        } message: {
            Text("Pausiert bleibt die Simulation gespeichert, und die Uhr steht still. Beim Abbrechen wird sie nicht gewertet und gelöscht.")
        }
    }

    // MARK: Bars

    private var topBar: some View {
        VStack(spacing: 10) {
            HStack {
                Button {
                    confirmCancel = true
                } label: {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .foregroundStyle(Theme.primaryText)
                        .frame(width: 40, height: 40)
                        .background(Theme.card, in: Circle())
                        .overlay(Circle().strokeBorder(Theme.cardBorder))
                }
                .accessibilityLabel("Simulation verlassen")

                Spacer()

                VStack(spacing: 1) {
                    Text(exam.paper.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.secondaryText)
                        .lineLimit(1)
                    Text("Frage \(exam.currentIndex + 1) / \(exam.items.count)")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(Theme.primaryText)
                }
                .accessibilityElement(children: .combine)

                Spacer()

                Button {
                    withAnimation {
                        if exam.isPaused { exam.resume() } else { exam.pause() }
                    }
                } label: {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        let remaining = exam.remaining(at: context.date)
                        Label(ExamScreen.clock(remaining), systemImage: exam.isPaused ? "play.fill" : "pause.fill")
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(remaining < 300 ? Theme.wrong : Theme.primaryText)
                            .padding(.horizontal, 10)
                            .frame(height: 40)
                            .background(exam.isPaused ? Theme.accent.opacity(0.12) : Theme.card, in: Capsule())
                            .overlay(Capsule().strokeBorder(exam.isPaused ? Theme.accent : Theme.cardBorder))
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(exam.isPaused ? "Fortsetzen" : "Pause")
                .accessibilityValue("Restzeit \(ExamScreen.clock(exam.remaining(at: Date())))")
            }

            CapsuleProgressBar(
                value: exam.items.isEmpty ? 0 : Double(exam.answeredCount) / Double(exam.items.count),
                tint: Theme.turquoise
            )
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    private var bottomBar: some View {
        HStack(spacing: 12) {
            Button {
                exam.previous()
            } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(exam.currentIndex == 0)
            .accessibilityLabel("Vorherige Frage")

            Button {
                showOverview = true
            } label: {
                Label("\(exam.answeredCount)/\(exam.items.count)", systemImage: "square.grid.3x3.fill")
                    .monospacedDigit()
            }
            .buttonStyle(SecondaryButtonStyle())
            .accessibilityLabel("Übersicht, \(exam.answeredCount) von \(exam.items.count) beantwortet")

            if exam.isLastQuestion {
                Button {
                    confirmSubmit = true
                } label: {
                    Label("Abgeben", systemImage: "paperplane.fill")
                }
                .buttonStyle(PrimaryButtonStyle())
            } else {
                Button {
                    exam.next()
                } label: {
                    Label("Weiter", systemImage: "chevron.right")
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Theme.background.shadow(.drop(color: Theme.shadow, radius: 8, y: -2)))
    }

    // MARK: Time limit

    /// Hands the paper in automatically when the time is up.
    private func watchTimeLimit() async {
        while !Task.isCancelled && !exam.isFinished {
            if exam.remaining(at: Date()) <= 0 {
                withAnimation { _ = exam.submit() }
                return
            }
            try? await Task.sleep(nanoseconds: 1_000_000_000)
        }
    }

    static func clock(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded(.up))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

// MARK: - Paused

/// Shown instead of the question while the clock is paused; the question is hidden.
private struct ExamPausedView: View {
    let exam: ExamSession
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: "pause.circle.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(Theme.accentGradient)
                    .padding(.top, 36)
                Text("Pausiert")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(Theme.primaryText)
                VStack(spacing: 6) {
                    Text("Restzeit \(ExamScreen.clock(exam.remaining(at: Date())))")
                        .font(.title3.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Theme.primaryText)
                    Text("Frage \(exam.currentIndex + 1) von \(exam.items.count) · \(exam.answeredCount) beantwortet")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }
                Text("Die Uhr ist angehalten und die Fragen sind ausgeblendet. Die Simulation ist gespeichert – du kannst die App auch schließen und später weitermachen.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                VStack(spacing: 12) {
                    Button {
                        withAnimation { exam.resume() }
                    } label: {
                        Label("Fortsetzen", systemImage: "play.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    Button {
                        model.closeExam()
                    } label: {
                        Text("Später fortsetzen").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
                .padding(.top, 8)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

// MARK: - Question

private struct ExamQuestionView: View {
    let item: ExamSession.Item
    let partTitle: String?
    let position: Int
    let selected: Int?
    let answerOrder: [Int]
    let onSelect: (Int) -> Void

    private static let letters = ["A", "B", "C", "D", "E", "F", "G", "H"]

    var body: some View {
        let question = item.question
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Chip(text: "Nr. \(question.number)", systemImage: "number")
                Chip(text: Question.shortTopicName(question.topic), systemImage: Theme.icon(forTopic: question.topic), tint: Theme.ocean)
                Spacer(minLength: 0)
            }

            Text(question.question)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.primaryText)
                .fixedSize(horizontal: false, vertical: true)

            if let image = question.image {
                QuestionImageView(name: image)
            }

            VStack(spacing: 10) {
                ForEach(Array(answerOrder.enumerated()), id: \.element) { displayPosition, index in
                    ExamAnswerButton(
                        letter: displayPosition < Self.letters.count ? Self.letters[displayPosition] : "\(displayPosition + 1)",
                        text: question.answers[index],
                        isSelected: selected == index
                    ) {
                        onSelect(index)
                    }
                }
            }
        }
    }
}

private struct ExamAnswerButton: View {
    let letter: String
    let text: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(letter)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(isSelected ? .white : Theme.accent)
                    .frame(width: 32, height: 32)
                    .background(isSelected ? Theme.accent : Theme.accent.opacity(0.12), in: Circle())
                Text(text)
                    .font(.body)
                    .foregroundStyle(Theme.primaryText)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Theme.accent)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isSelected ? Theme.accent.opacity(0.1) : Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(isSelected ? Theme.accent : Theme.cardBorder, lineWidth: isSelected ? 2 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityLabel("Antwort \(letter): \(text)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Overview

private struct ExamOverviewSheet: View {
    let exam: ExamSession
    let handIn: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: 10)], spacing: 10) {
                    ForEach(Array(exam.items.enumerated()), id: \.element.id) { index, item in
                        let answered = exam.selections[item.id] != nil
                        Button {
                            exam.go(to: index)
                            dismiss()
                        } label: {
                            Text("\(index + 1)")
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(answered ? .white : Theme.primaryText)
                                .frame(width: 52, height: 52)
                                .background(answered ? Theme.accent : Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(index == exam.currentIndex ? Theme.turquoise : Theme.cardBorder,
                                                      lineWidth: index == exam.currentIndex ? 3 : 1)
                                )
                        }
                        .accessibilityLabel("Frage \(index + 1), \(answered ? "beantwortet" : "offen")")
                    }
                }
                .padding(16)

                Button(action: handIn) {
                    Label("Prüfung abgeben", systemImage: "paperplane.fill")
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("\(exam.answeredCount) von \(exam.items.count) beantwortet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
    }
}
