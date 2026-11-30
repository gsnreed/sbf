import Foundation
@testable import BoatLicence

enum TestData {
    static func question(_ number: Int, topic: String = "Navigation", image: String? = nil) -> Question {
        Question(
            id: String(format: "t%03d", number),
            number: number,
            topic: topic,
            question: "Test question \(number)?",
            answers: ["A", "B", "C", "D"],
            correctAnswer: number % 4,
            explanation: number.isMultiple(of: 2) ? "Explanation \(number)" : nil,
            image: image
        )
    }

    /// 10 questions across three topics.
    static let questions: [Question] = (1...10).map { number in
        let topic: String
        switch number {
        case 1...4: topic = "Navigation"
        case 5...7: topic = "Buoyage"
        default: topic = "Safety"
        }
        return question(number, topic: topic)
    }

    static func makeModel(questions: [Question] = TestData.questions) -> (AppModel, InMemoryProgressStore) {
        let store = InMemoryProgressStore()
        let progress = ProgressManager(store: store)
        return (AppModel(questions: questions, progress: progress), store)
    }

    static func temporaryFileURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("BoatLicenceTests-\(UUID().uuidString)", isDirectory: true)
            .appendingPathComponent("progress.json")
    }
}

extension LearningSession {
    /// Answers the current question correctly or wrongly.
    @discardableResult
    func answer(correct: Bool) -> SessionAnswer? {
        guard let question = currentQuestion else { return nil }
        let index = correct ? question.correctAnswer : (question.correctAnswer + 1) % question.answers.count
        return selectAnswer(index)
    }
}
