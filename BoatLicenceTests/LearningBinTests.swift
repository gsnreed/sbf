import XCTest
@testable import BoatLicence

/// Verifies the exact five-bin progression table.
final class LearningBinTests: XCTestCase {

    private func progress(afterAnswers answers: [Bool]) -> QuestionProgress {
        var progress = QuestionProgress()
        for answer in answers {
            progress.record(correct: answer)
        }
        return progress
    }

    func testNewQuestionStartsInNotAnswered() {
        let progress = QuestionProgress()
        XCTAssertEqual(progress.bin, .notAnswered)
        XCTAssertEqual(progress.consecutiveCorrect, 0)
        XCTAssertEqual(progress.totalAttempts, 0)
        XCTAssertNil(progress.lastAttempt)
    }

    func testNotAnsweredCorrectGoesTo1x() {
        XCTAssertEqual(progress(afterAnswers: [true]).bin, .correct1)
    }

    func testWrongAnsweredCorrectGoesTo1x() {
        XCTAssertEqual(progress(afterAnswers: [false, true]).bin, .correct1)
    }

    func test1xCorrectGoesTo2x() {
        XCTAssertEqual(progress(afterAnswers: [true, true]).bin, .correct2)
    }

    func test2xCorrectGoesTo3x() {
        XCTAssertEqual(progress(afterAnswers: [true, true, true]).bin, .mastered)
    }

    func test3xCorrectStaysMasteredAndStreakIsCapped() {
        let result = progress(afterAnswers: [true, true, true, true, true])
        XCTAssertEqual(result.bin, .mastered)
        XCTAssertEqual(result.consecutiveCorrect, 3)
    }

    func testWrongFromEveryBinGoesToWrongAnswered() {
        // Reach each bin, then answer wrongly.
        let paths: [[Bool]] = [[], [false], [true], [true, true], [true, true, true]]
        for path in paths {
            let result = progress(afterAnswers: path + [false])
            XCTAssertEqual(result.bin, .wrong, "path \(path)")
            XCTAssertEqual(result.consecutiveCorrect, 0, "path \(path)")
        }
    }

    func testLatestAnswerDecidesBinNotTotals() {
        // 15 correct answers, then one wrong: must be Wrong Answered, not mastered.
        let result = progress(afterAnswers: Array(repeating: true, count: 15) + [false])
        XCTAssertEqual(result.bin, .wrong)
        XCTAssertEqual(result.totalCorrect, 15)
        XCTAssertEqual(result.totalIncorrect, 1)
        XCTAssertEqual(result.totalAttempts, 16)
    }

    func testMasteryRequiresThreeConsecutive() {
        // Correct, correct, wrong, correct, correct: only 2 in a row.
        XCTAssertEqual(progress(afterAnswers: [true, true, false, true, true]).bin, .correct2)
        XCTAssertEqual(progress(afterAnswers: [true, true, false, true, true, true]).bin, .mastered)
    }

    func testCountersAndDate() {
        var progress = QuestionProgress()
        let date = Date(timeIntervalSince1970: 1_000)
        progress.record(correct: true, at: date)
        progress.record(correct: false, at: date.addingTimeInterval(60))
        progress.record(correct: true, at: date.addingTimeInterval(120))
        XCTAssertEqual(progress.totalAttempts, 3)
        XCTAssertEqual(progress.totalCorrect, 2)
        XCTAssertEqual(progress.totalIncorrect, 1)
        XCTAssertEqual(progress.consecutiveCorrect, 1)
        XCTAssertEqual(progress.lastAttempt, date.addingTimeInterval(120))
    }

    func testNormalizeFixesInconsistentStoredBin() {
        var stale = QuestionProgress()
        stale.totalAttempts = 4
        stale.consecutiveCorrect = 7
        stale.bin = .notAnswered
        let fixed = stale.normalized()
        XCTAssertEqual(fixed.consecutiveCorrect, 3)
        XCTAssertEqual(fixed.bin, .mastered)
    }
}
