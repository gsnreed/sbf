import XCTest
@testable import BoatLicence

final class StatisticsAndSearchTests: XCTestCase {

    func testFreshStatistics() {
        let (model, _) = TestData.makeModel()
        let stats = model.statistics
        XCTAssertEqual(stats.totalQuestions, 10)
        XCTAssertEqual(stats.count(in: .notAnswered), 10)
        XCTAssertEqual(stats.answeredQuestions, 0)
        XCTAssertEqual(stats.totalAttempts, 0)
        XCTAssertNil(stats.accuracy)
        XCTAssertEqual(stats.masteryProgress, 0)
    }

    func testStatisticsUpdateAfterAnswers() throws {
        let (model, _) = TestData.makeModel()
        model.progress.recordAnswer(for: "t001", correct: false)
        model.progress.recordAnswer(for: "t002", correct: true)
        for _ in 0..<2 { model.progress.recordAnswer(for: "t003", correct: true) }
        for _ in 0..<3 { model.progress.recordAnswer(for: "t004", correct: true) }

        let stats = model.statistics
        XCTAssertEqual(stats.count(in: .notAnswered), 6)
        XCTAssertEqual(stats.count(in: .wrong), 1)
        XCTAssertEqual(stats.count(in: .correct1), 1)
        XCTAssertEqual(stats.count(in: .correct2), 1)
        XCTAssertEqual(stats.count(in: .mastered), 1)
        XCTAssertEqual(stats.answeredQuestions, 4)
        XCTAssertEqual(stats.totalAttempts, 7)
        XCTAssertEqual(stats.totalCorrect, 6)
        XCTAssertEqual(try XCTUnwrap(stats.accuracy), 6.0 / 7.0, accuracy: 0.0001)
        // Streak points: 0 + 1 + 2 + 3 = 6 of 30.
        XCTAssertEqual(stats.masteryProgress, 0.2, accuracy: 0.0001)
        // Every question is in exactly one bin.
        XCTAssertEqual(LearningBin.allCases.map { stats.count(in: $0) }.reduce(0, +), stats.totalQuestions)
    }

    func testTopicStatistics() {
        let (model, _) = TestData.makeModel()
        for _ in 0..<3 { model.progress.recordAnswer(for: "t005", correct: true) }
        let buoyage = model.statistics(forTopic: "Buoyage")
        XCTAssertEqual(buoyage.totalQuestions, 3)
        XCTAssertEqual(buoyage.masteredQuestions, 1)
        XCTAssertEqual(model.statistics(forTopic: "Navigation").masteredQuestions, 0)
    }

    func testProgressForQuestionsNotInDatabaseIsIgnored() {
        let (model, _) = TestData.makeModel()
        model.progress.recordAnswer(for: "removed-question", correct: true)
        XCTAssertEqual(model.statistics.totalAttempts, 0)
    }

    func testShortTopicNames() {
        XCTAssertEqual(Question.shortTopicName("Spezifische Fragen Binnen"), "Binnen")
        XCTAssertEqual(Question.shortTopicName("Spezifische Fragen Segeln"), "Segeln")
        XCTAssertEqual(Question.shortTopicName("Basisfragen"), "Basisfragen")
        XCTAssertEqual(Question.shortTopicName("Spezifische Fragen "), "Spezifische Fragen ")
        XCTAssertEqual(SessionMode.topic("Spezifische Fragen Segeln").title, "Segeln")
    }

    func testTopicsKeepDatabaseOrder() {
        let (model, _) = TestData.makeModel()
        XCTAssertEqual(model.topics, ["Navigation", "Buoyage", "Safety"])
    }

    // MARK: Search

    func testSearchByNumber() {
        let (model, _) = TestData.makeModel()
        XCTAssertEqual(model.search("7").first?.id, "t007")
        XCTAssertEqual(model.search("#7").first?.id, "t007")
        XCTAssertEqual(model.search(" 10 ").first?.id, "t010")
    }

    func testSearchByText() {
        let (model, _) = TestData.makeModel()
        XCTAssertEqual(model.search("question 3?").map(\.id), ["t003"])
        XCTAssertEqual(model.search("BUOYAGE").count, 3)
        XCTAssertTrue(model.search("no such text").isEmpty)
        XCTAssertEqual(model.search("").count, 10)
    }

    func testSearchWithinTopic() {
        let (model, _) = TestData.makeModel()
        let pool = model.questions(inTopic: "Safety")
        XCTAssertEqual(model.search("9", in: pool).map(\.id), ["t009"])
        XCTAssertTrue(model.search("1", in: pool).allSatisfy { $0.topic == "Safety" })
    }
}
