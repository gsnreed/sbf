import Foundation

/// The kind of learning session. Codable so an interrupted session can be resumed.
enum SessionMode: Codable, Hashable {
    /// Every question in database order ("1 bis Ende").
    case sequential
    /// Every question, shuffled.
    case random
    /// Questions currently in one bin, shuffled.
    case bin(LearningBin)
    /// Questions of one topic in database order.
    case topic(String)
    /// Bookmarked questions in database order.
    case bookmarks
    /// A fixed list of questions (e.g. reviewing the mistakes of the last session).
    case review([String])

    var title: String {
        switch self {
        case .sequential: return "1 bis Ende"
        case .random: return "Zufällig"
        case .bin(let bin): return bin.title
        case .topic(let topic): return Question.shortTopicName(topic)
        case .bookmarks: return "Merkliste"
        case .review: return "Fehler wiederholen"
        }
    }
}

/// The result of answering one question within a session.
struct SessionAnswer: Codable, Equatable {
    let selectedIndex: Int
    let wasCorrect: Bool
    let previousBin: LearningBin
    let newBin: LearningBin

    /// True when this answer moved the question into the mastered bin.
    var reachedMastery: Bool { newBin == .mastered && previousBin != .mastered }
}

/// A snapshot of an unfinished session, persisted so it can be resumed after the app closes.
struct SavedSession: Codable, Equatable {
    let id: UUID
    let mode: SessionMode
    let questionIDs: [String]
    let currentQuestionID: String?
    let currentIndex: Int
    let answers: [String: SessionAnswer]
    /// Shuffled answer order per question; optional so sessions saved by older versions still load.
    let answerOrders: [String: [Int]]?
    let updatedAt: Date

    var answeredCount: Int { answers.count }
}

/// Summary shown when a session ends.
struct SessionSummary: Equatable {
    let totalQuestions: Int
    let answered: Int
    let correct: Int
    let newlyMastered: Int
    /// IDs of wrongly answered questions, in the order they appeared.
    let incorrectQuestionIDs: [String]

    var incorrect: Int { answered - correct }
    var skipped: Int { totalQuestions - answered }
    var accuracy: Double? { answered > 0 ? Double(correct) / Double(answered) : nil }
}
