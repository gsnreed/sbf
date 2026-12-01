import Foundation
import Observation

/// A running exam simulation: like the real exam sheet there is no feedback while answering,
/// answers can be changed until the paper is handed in, and time is limited.
///
/// The clock can be paused; while paused no time is used. Every change is saved
/// (`ProgressManager.savedExam`), so the exam can be resumed after leaving the app.
@Observable
final class ExamSession: Identifiable {
    struct Item: Identifiable, Equatable {
        let question: Question
        /// The `ExamPart.id` this question belongs to.
        let partID: String

        var id: String { question.id }
    }

    let id: UUID
    let paper: ExamPaper
    let licenceTitle: String
    let items: [Item]
    let answerOrders: [String: [Int]]

    private(set) var currentIndex = 0
    /// Selected answer per question ID (index into `question.answers`).
    private(set) var selections: [String: Int] = [:]
    private(set) var result: ExamResult? = nil
    /// Start of the current running stretch; `nil` while the clock is paused.
    private(set) var runningSince: Date? = nil
    /// Time used before the current running stretch.
    private var elapsedBefore: TimeInterval

    private let progress: ProgressManager

    /// - Parameters:
    ///   - answerOrders: shuffled answer orders to keep (when resuming); missing ones are created.
    ///   - elapsed: time already used (when resuming).
    ///   - paused: start with the clock paused (when resuming).
    ///   - startedAt: when the clock starts running.
    init(
        id: UUID = UUID(),
        paper: ExamPaper,
        licenceTitle: String,
        items: [Item],
        answerOrders: [String: [Int]] = [:],
        selections: [String: Int] = [:],
        currentIndex: Int = 0,
        elapsed: TimeInterval = 0,
        paused: Bool = false,
        progress: ProgressManager,
        startedAt: Date = Date()
    ) {
        self.id = id
        self.paper = paper
        self.licenceTitle = licenceTitle
        self.items = items
        self.answerOrders = LearningSession.makeAnswerOrders(for: items.map(\.question), keeping: answerOrders)
        let itemsByID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
        self.selections = selections.filter { id, answer in
            itemsByID[id]?.question.answers.indices.contains(answer) ?? false
        }
        self.currentIndex = items.isEmpty ? 0 : min(max(currentIndex, 0), items.count - 1)
        self.elapsedBefore = max(0, elapsed)
        self.runningSince = paused ? nil : startedAt
        self.progress = progress
    }

    // MARK: Time

    var timeLimit: TimeInterval { TimeInterval(paper.minutes * 60) }

    /// Time used up to `date`; pauses are not counted.
    func elapsed(at date: Date) -> TimeInterval {
        elapsedBefore + (runningSince.map { max(0, date.timeIntervalSince($0)) } ?? 0)
    }

    func remaining(at date: Date) -> TimeInterval {
        max(0, timeLimit - elapsed(at: date))
    }

    var isPaused: Bool { runningSince == nil && result == nil }

    /// Stops the clock and saves the exam. Does nothing when already paused or handed in.
    func pause(at date: Date = Date()) {
        guard result == nil, let since = runningSince else { return }
        elapsedBefore += max(0, date.timeIntervalSince(since))
        runningSince = nil
        saveState(at: date)
    }

    /// Starts the clock again.
    func resume(at date: Date = Date()) {
        guard result == nil, runningSince == nil else { return }
        runningSince = date
        saveState(at: date)
    }

    // MARK: State

    var currentItem: Item? {
        items.indices.contains(currentIndex) ? items[currentIndex] : nil
    }

    var answeredCount: Int { selections.count }
    var unansweredCount: Int { items.count - selections.count }
    var isFinished: Bool { result != nil }
    var isLastQuestion: Bool { currentIndex >= items.count - 1 }

    func answerOrder(for question: Question) -> [Int] {
        answerOrders[question.id] ?? Array(question.answers.indices)
    }

    func part(for item: Item) -> ExamPart? {
        paper.parts.first { $0.id == item.partID }
    }

    // MARK: Actions

    /// Answers and navigation are only possible while the clock runs.
    func select(_ answerIndex: Int) {
        guard result == nil, !isPaused, let item = currentItem, item.question.answers.indices.contains(answerIndex) else { return }
        selections[item.id] = answerIndex
        saveState()
    }

    func go(to index: Int) {
        guard result == nil, !isPaused, items.indices.contains(index), index != currentIndex else { return }
        currentIndex = index
        saveState()
    }

    func next() { go(to: currentIndex + 1) }
    func previous() { go(to: currentIndex - 1) }

    /// Hands in the paper: scores every part, records the answered questions in the learning
    /// progress, stores the result in the history and removes the saved exam.
    /// Calling it again returns the same result.
    @discardableResult
    func submit(at date: Date = Date()) -> ExamResult {
        if let result { return result }
        let used = elapsed(at: date)
        let partResults = paper.simulatedParts.map { part -> ExamPartResult in
            let partItems = items.filter { $0.partID == part.id }
            let correct = partItems.filter { selections[$0.id] == $0.question.correctAnswer }.count
            return ExamPartResult(title: part.title, correct: correct, total: partItems.count, passMark: part.passMark)
        }
        for item in items {
            if let selected = selections[item.id] {
                progress.recordAnswer(for: item.id, correct: item.question.isCorrect(selected), at: date)
            }
        }
        let finished = ExamResult(
            id: id,
            date: date,
            licenceTitle: licenceTitle,
            paperTitle: paper.title,
            parts: partResults,
            notSimulated: paper.partsOutsideApp.map(\.title),
            secondsUsed: Int(min(timeLimit, used).rounded()),
            timeLimitSeconds: Int(timeLimit)
        )
        elapsedBefore = used
        runningSince = nil
        result = finished
        progress.clearSavedExam(id: id)
        progress.addExamResult(finished)
        return finished
    }

    /// Questions answered wrongly or not at all, in exam order.
    var missedQuestionIDs: [String] {
        items.filter { selections[$0.id] != $0.question.correctAnswer }.map(\.id)
    }

    // MARK: Saving

    func snapshot(at date: Date = Date()) -> SavedExam {
        SavedExam(
            id: id,
            paper: paper,
            licenceTitle: licenceTitle,
            items: items.map { SavedExam.Item(questionID: $0.id, partID: $0.partID) },
            answerOrders: answerOrders,
            selections: selections,
            currentIndex: currentIndex,
            elapsedSeconds: elapsed(at: date),
            updatedAt: date
        )
    }

    /// Saves the exam so it can be resumed; does nothing once it has been handed in.
    func saveState(at date: Date = Date()) {
        guard result == nil else { return }
        progress.saveExam(snapshot(at: date))
    }

    /// Removes the saved exam without scoring it (cancel).
    func discard() {
        guard result == nil else { return }
        runningSince = nil
        progress.clearSavedExam(id: id)
    }
}
