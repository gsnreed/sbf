import Foundation

/// Aggregated statistics for a set of questions. A pure value: recomputed from the
/// current progress whenever a view needs it, so it is always up to date.
struct LearningStatistics: Equatable {
    let totalQuestions: Int
    let binCounts: [LearningBin: Int]
    let totalAttempts: Int
    let totalCorrect: Int
    let totalIncorrect: Int
    /// Sum of all current streaks (0–3 per question); used for the overall progress.
    let streakPoints: Int

    init(questions: [Question], progressFor: (String) -> QuestionProgress) {
        var counts: [LearningBin: Int] = [:]
        for bin in LearningBin.allCases { counts[bin] = 0 }
        var attempts = 0
        var correct = 0
        var incorrect = 0
        var points = 0

        for question in questions {
            let entry = progressFor(question.id)
            counts[entry.bin, default: 0] += 1
            attempts += entry.totalAttempts
            correct += entry.totalCorrect
            incorrect += entry.totalIncorrect
            points += entry.consecutiveCorrect
        }

        totalQuestions = questions.count
        binCounts = counts
        totalAttempts = attempts
        totalCorrect = correct
        totalIncorrect = incorrect
        streakPoints = points
    }

    func count(in bin: LearningBin) -> Int {
        binCounts[bin, default: 0]
    }

    func fraction(in bin: LearningBin) -> Double {
        totalQuestions > 0 ? Double(count(in: bin)) / Double(totalQuestions) : 0
    }

    var answeredQuestions: Int { totalQuestions - count(in: .notAnswered) }
    var masteredQuestions: Int { count(in: .mastered) }

    /// Share of all answers that were correct, or `nil` before the first answer.
    var accuracy: Double? {
        totalAttempts > 0 ? Double(totalCorrect) / Double(totalAttempts) : nil
    }

    /// Overall learning progress: 100 % when every question is mastered.
    var masteryProgress: Double {
        guard totalQuestions > 0 else { return 0 }
        return Double(streakPoints) / Double(totalQuestions * LearningBin.masteryStreak)
    }

    /// Share of questions answered at least once.
    var answeredFraction: Double {
        totalQuestions > 0 ? Double(answeredQuestions) / Double(totalQuestions) : 0
    }
}
