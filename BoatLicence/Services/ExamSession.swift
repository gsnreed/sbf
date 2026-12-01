import Foundation
import Observation

/// A running exam simulation: like the real exam sheet there is no feedback while answering,
/// answers can be changed until the paper is handed in, and time is limited.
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
    let startedAt: Date

    private(set) var currentIndex = 0
    /// Selected answer per question ID (index into `question.answers`).
    private(set) var selections: [String: Int] = [:]
    private(set) var result: ExamResult? = nil

    private let progress: ProgressManager

    init(
        id: UUID = UUID(),
        paper: ExamPaper,
        licenceTitle: String,
        items: [Item],
        progress: ProgressManager,
        startedAt: Date = Date()
    ) {
        self.id = id
        self.paper = paper
        self.licenceTitle = licenceTitle
        self.items = items
        self.answerOrders = LearningSession.makeAnswerOrders(for: items.map(\.question), keeping: [:])
        self.progress = progress
        self.startedAt = startedAt
    }

    // MARK: State

    var timeLimit: TimeInterval { TimeInterval(paper.minutes * 60) }

    func remaining(at date: Date) -> TimeInterval {
        max(0, timeLimit - date.timeIntervalSince(startedAt))
    }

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

    func select(_ answerIndex: Int) {
        guard result == nil, let item = currentItem, item.question.answers.indices.contains(answerIndex) else { return }
        selections[item.id] = answerIndex
    }

    func go(to index: Int) {
        guard result == nil, items.indices.contains(index) else { return }
        currentIndex = index
    }

    func next() { go(to: currentIndex + 1) }
    func previous() { go(to: currentIndex - 1) }

    /// Hands in the paper: scores every part, records the answered questions in the learning
    /// progress and stores the result in the history. Calling it again returns the same result.
    @discardableResult
    func submit(at date: Date = Date()) -> ExamResult {
        if let result { return result }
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
            secondsUsed: Int(min(timeLimit, max(0, date.timeIntervalSince(startedAt))).rounded()),
            timeLimitSeconds: Int(timeLimit)
        )
        result = finished
        progress.addExamResult(finished)
        return finished
    }

    /// Questions answered wrongly or not at all, in exam order.
    var missedQuestionIDs: [String] {
        items.filter { selections[$0.id] != $0.question.correctAnswer }.map(\.id)
    }
}
