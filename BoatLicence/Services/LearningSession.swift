import Foundation
import Observation

/// Drives one learning session: a fixed, ordered list of questions decided when the
/// session starts. Questions never repeat within a session, even when their bin changes.
@Observable
final class LearningSession: Identifiable {
    let id: UUID
    let mode: SessionMode
    let questions: [Question]

    private(set) var currentIndex: Int
    /// Answers given in this session, keyed by question ID. A question can be answered only once.
    private(set) var answers: [String: SessionAnswer]
    private(set) var isFinished = false
    /// Set when the latest answer mastered a question; the UI shows a celebration and clears it.
    private(set) var celebrationQuestionID: String? = nil
    /// The most recent answer, used for haptic feedback.
    private(set) var lastAnswer: SessionAnswer? = nil
    /// Display order of the answers per question ID: `answerOrders[id][position]` is the index into
    /// `question.answers` shown at that position. Shuffled once per session, so the correct answer
    /// is not always in the same place (in the catalogue it is always the first one).
    let answerOrders: [String: [Int]]

    private let progress: ProgressManager

    init(
        id: UUID = UUID(),
        mode: SessionMode,
        questions: [Question],
        startIndex: Int = 0,
        answers: [String: SessionAnswer] = [:],
        answerOrders: [String: [Int]] = [:],
        progress: ProgressManager
    ) {
        self.id = id
        self.mode = mode
        self.questions = questions
        self.currentIndex = questions.isEmpty ? 0 : min(max(startIndex, 0), questions.count - 1)
        self.answers = answers
        self.answerOrders = LearningSession.makeAnswerOrders(for: questions, keeping: answerOrders)
        self.progress = progress
    }

    /// Keeps valid saved orders (e.g. when resuming) and shuffles the answers of every other question.
    static func makeAnswerOrders(for questions: [Question], keeping existing: [String: [Int]]) -> [String: [Int]] {
        var orders: [String: [Int]] = [:]
        for question in questions {
            let indices = Array(question.answers.indices)
            if let saved = existing[question.id], saved.sorted() == indices {
                orders[question.id] = saved
            } else {
                orders[question.id] = indices.shuffled()
            }
        }
        return orders
    }

    // MARK: State

    var currentQuestion: Question? {
        questions.indices.contains(currentIndex) ? questions[currentIndex] : nil
    }

    /// The order in which the answers of a question are shown (indices into `question.answers`).
    func answerOrder(for question: Question) -> [Int] {
        answerOrders[question.id] ?? Array(question.answers.indices)
    }

    var currentAnswer: SessionAnswer? {
        currentQuestion.flatMap { answers[$0.id] }
    }

    var isCurrentAnswered: Bool { currentAnswer != nil }
    var position: Int { currentIndex + 1 }
    var count: Int { questions.count }
    var answeredCount: Int { answers.count }
    var correctCount: Int { answers.values.filter(\.wasCorrect).count }
    var canGoBack: Bool { currentIndex > 0 }
    var isLastQuestion: Bool { currentIndex >= questions.count - 1 }
    var progressFraction: Double { count > 0 ? Double(position) / Double(count) : 0 }

    // MARK: Actions

    /// Answers the current question. Returns `nil` (and changes nothing) if it was already answered.
    @discardableResult
    func selectAnswer(_ index: Int) -> SessionAnswer? {
        guard !isFinished,
              let question = currentQuestion,
              answers[question.id] == nil,
              question.answers.indices.contains(index)
        else { return nil }

        let correct = question.isCorrect(index)
        let change = progress.recordAnswer(for: question.id, correct: correct)
        let answer = SessionAnswer(
            selectedIndex: index,
            wasCorrect: correct,
            previousBin: change.from,
            newBin: change.to
        )
        answers[question.id] = answer
        lastAnswer = answer
        if answer.reachedMastery {
            celebrationQuestionID = question.id
        }
        saveState()
        return answer
    }

    /// Moves to the next question, or finishes the session after the last one.
    func goToNext() {
        guard !isFinished else { return }
        if isLastQuestion {
            finish()
        } else {
            currentIndex += 1
            saveState()
        }
    }

    func goBack() {
        guard canGoBack, !isFinished else { return }
        currentIndex -= 1
        saveState()
    }

    /// Ends the session and removes it from the resumable state.
    func finish() {
        isFinished = true
        progress.clearSavedSession(id: id)
    }

    func clearCelebration() {
        celebrationQuestionID = nil
    }

    // MARK: Persistence

    var snapshot: SavedSession {
        SavedSession(
            id: id,
            mode: mode,
            questionIDs: questions.map(\.id),
            currentQuestionID: currentQuestion?.id,
            currentIndex: currentIndex,
            answers: answers,
            answerOrders: answerOrders,
            updatedAt: Date()
        )
    }

    /// Persists the session so it can be resumed if the app is closed.
    func saveState() {
        guard !isFinished else { return }
        progress.saveSession(snapshot)
    }

    // MARK: Summary

    var summary: SessionSummary {
        var correct = 0
        var mastered = 0
        var incorrectIDs: [String] = []
        for question in questions {
            guard let answer = answers[question.id] else { continue }
            if answer.wasCorrect { correct += 1 } else { incorrectIDs.append(question.id) }
            if answer.reachedMastery { mastered += 1 }
        }
        return SessionSummary(
            totalQuestions: questions.count,
            answered: answers.count,
            correct: correct,
            newlyMastered: mastered,
            incorrectQuestionIDs: incorrectIDs
        )
    }
}
