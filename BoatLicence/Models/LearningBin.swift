import Foundation

/// The five learning bins. Every question is in exactly one bin at any time.
/// The bin is derived from the *current* run of consecutive correct answers,
/// not from the total number of attempts.
enum LearningBin: Int, CaseIterable, Codable, Identifiable, Comparable {
    case notAnswered = 0
    case wrong = 1
    case correct1 = 2
    case correct2 = 3
    case mastered = 4

    var id: Int { rawValue }

    /// The highest streak that is tracked. Three in a row means mastered.
    static let masteryStreak = 3

    var title: String {
        switch self {
        case .notAnswered: return "Unbeantwortet"
        case .wrong: return "Falsch beantwortet"
        case .correct1: return "1x richtig"
        case .correct2: return "2x richtig"
        case .mastered: return "3x richtig"
        }
    }

    var subtitle: String {
        switch self {
        case .notAnswered: return "Noch nie beantwortet"
        case .wrong: return "Letzte Antwort war falsch"
        case .correct1: return "Einmal in Folge richtig"
        case .correct2: return "Zweimal in Folge richtig"
        case .mastered: return "Gemeistert"
        }
    }

    /// Derives the bin from a question's answer history.
    static func bin(consecutiveCorrect: Int, hasBeenAnswered: Bool) -> LearningBin {
        guard hasBeenAnswered else { return .notAnswered }
        switch consecutiveCorrect {
        case ..<1: return .wrong
        case 1: return .correct1
        case 2: return .correct2
        default: return .mastered
        }
    }

    static func < (lhs: LearningBin, rhs: LearningBin) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
