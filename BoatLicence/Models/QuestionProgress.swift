import Foundation

/// The persisted learning state of a single question.
struct QuestionProgress: Codable, Equatable {
    /// Current run of correct answers, capped at `LearningBin.masteryStreak`.
    var consecutiveCorrect: Int = 0
    var totalAttempts: Int = 0
    var totalCorrect: Int = 0
    var totalIncorrect: Int = 0
    var lastAttempt: Date?
    var bin: LearningBin = .notAnswered

    /// Applies one answer according to the progression rules:
    /// a correct answer increases the streak (max 3), a wrong answer resets it to 0
    /// and moves the question to `Wrong Answered`.
    mutating func record(correct: Bool, at date: Date = Date()) {
        totalAttempts += 1
        lastAttempt = date
        if correct {
            totalCorrect += 1
            consecutiveCorrect = min(consecutiveCorrect + 1, LearningBin.masteryStreak)
        } else {
            totalIncorrect += 1
            consecutiveCorrect = 0
        }
        bin = LearningBin.bin(consecutiveCorrect: consecutiveCorrect, hasBeenAnswered: true)
    }

    /// Recomputes the stored bin from the counters (guards against stale saved data).
    func normalized() -> QuestionProgress {
        var copy = self
        copy.consecutiveCorrect = min(max(consecutiveCorrect, 0), LearningBin.masteryStreak)
        copy.bin = LearningBin.bin(consecutiveCorrect: copy.consecutiveCorrect, hasBeenAnswered: totalAttempts > 0)
        return copy
    }
}
