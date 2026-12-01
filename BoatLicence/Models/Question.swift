import Foundation

/// A single multiple-choice question as stored in `questions.json`.
///
/// Required JSON fields: `id`, `question`, `answers`, `correctAnswer`.
/// Optional JSON fields: `number`, `topic`, `explanation`, `image`, `motor`.
/// Missing or empty optional fields are handled gracefully when decoding.
struct Question: Identifiable, Hashable, Codable {
    static let defaultTopic = "Allgemein"

    /// Short form of a topic for compact places such as chips and titles:
    /// "Spezifische Fragen Binnen" → "Binnen". Other names are returned unchanged.
    static func shortTopicName(_ topic: String) -> String {
        let prefix = "Spezifische Fragen "
        guard topic.hasPrefix(prefix), topic.count > prefix.count else { return topic }
        return String(topic.dropFirst(prefix.count))
    }

    let id: String
    let number: Int
    let topic: String
    let question: String
    let answers: [String]
    /// Zero-based index into `answers`.
    let correctAnswer: Int
    let explanation: String?
    /// Name of an image bundled with the app, e.g. `"frage_017"` (asset catalog) or `"frage_017.png"`.
    let image: String?
    /// JSON `"motor": true` marks engine questions ("Motorfragen"), which the sailing-only exam
    /// (Binnen S) leaves out. The official catalogue does not mark them, so this defaults to false.
    let isMotorQuestion: Bool

    init(
        id: String,
        number: Int,
        topic: String,
        question: String,
        answers: [String],
        correctAnswer: Int,
        explanation: String? = nil,
        image: String? = nil,
        isMotorQuestion: Bool = false
    ) {
        self.id = id
        self.number = number
        self.topic = topic
        self.question = question
        self.answers = answers
        self.correctAnswer = correctAnswer
        self.explanation = explanation
        self.image = image
        self.isMotorQuestion = isMotorQuestion
    }

    private enum CodingKeys: String, CodingKey {
        case id, number, topic, question, answers, correctAnswer, explanation, image
        case isMotorQuestion = "motor"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id).trimmingCharacters(in: .whitespacesAndNewlines)
        number = try container.decodeIfPresent(Int.self, forKey: .number) ?? 0
        topic = (try container.decodeIfPresent(String.self, forKey: .topic)).nonEmptyTrimmed ?? Question.defaultTopic
        question = try container.decode(String.self, forKey: .question)
        answers = try container.decode([String].self, forKey: .answers)
        correctAnswer = try container.decode(Int.self, forKey: .correctAnswer)
        explanation = (try container.decodeIfPresent(String.self, forKey: .explanation)).nonEmptyTrimmed
        image = (try container.decodeIfPresent(String.self, forKey: .image)).nonEmptyTrimmed
        isMotorQuestion = (try? container.decodeIfPresent(Bool.self, forKey: .isMotorQuestion)) ?? false
    }

    /// A question is usable if it has an ID, at least two answers and a correct answer index in range.
    var isValid: Bool {
        !id.isEmpty
            && !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && answers.count >= 2
            && answers.indices.contains(correctAnswer)
    }

    func isCorrect(_ answerIndex: Int) -> Bool {
        answerIndex == correctAnswer
    }

    func withNumber(_ newNumber: Int) -> Question {
        Question(
            id: id,
            number: newNumber,
            topic: topic,
            question: question,
            answers: answers,
            correctAnswer: correctAnswer,
            explanation: explanation,
            image: image,
            isMotorQuestion: isMotorQuestion
        )
    }
}

extension Optional where Wrapped == String {
    /// Returns the trimmed string, or `nil` if it is missing or blank.
    var nonEmptyTrimmed: String? {
        guard let value = self?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
            return nil
        }
        return value
    }
}
