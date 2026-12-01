import XCTest
@testable import BoatLicence

final class ExamTests: XCTestCase {

    /// Enough questions in every catalogue part for full exam papers.
    private let catalogue: [Question] = {
        func make(_ prefix: String, _ topic: String, _ count: Int, motorEvery: Int? = nil) -> [Question] {
            (1...count).map { i in
                Question(
                    id: "\(prefix)\(i)", number: i, topic: topic, question: "?",
                    answers: ["a", "b", "c", "d"], correctAnswer: 0,
                    isMotorQuestion: motorEvery.map { i % $0 == 0 } ?? false
                )
            }
        }
        return make("b", "Basisfragen", 20, motorEvery: 4)
            + make("i", "Spezifische Fragen Binnen", 40, motorEvery: 5)
            + make("s", "Spezifische Fragen Segeln", 15)
            + make("e", "Spezifische Fragen See", 40)
    }()

    private func papers(_ target: TargetLicence, _ owned: OwnedLicence) -> [ExamPaper] {
        guard case .exam(let requirement) = ExamTable.outcome(for: LicenceSelection(target: target, owned: owned)) else {
            return []
        }
        return ExamRules.papers(for: requirement)
    }

    private func makeModel(_ target: TargetLicence, _ owned: OwnedLicence = .none) -> (AppModel, InMemoryProgressStore) {
        let store = InMemoryProgressStore()
        let model = AppModel(questions: catalogue, progress: ProgressManager(store: store))
        model.setLicence(LicenceSelection(target: target, owned: owned))
        return (model, store)
    }

    // MARK: Papers

    func testBinnenAMIsOnePaperWithPassMarks() throws {
        let result = papers(.binnenAM, .none)
        XCTAssertEqual(result.count, 1)
        let paper = try XCTUnwrap(result.first)
        XCTAssertEqual(paper.title, "Prüfungsbogen Binnen")
        XCTAssertEqual(paper.minutes, 45)
        XCTAssertEqual(paper.parts.map(\.id), ["basis", "binnen"])
        XCTAssertEqual(paper.parts.map(\.passMark), [5, 18])
        XCTAssertEqual(paper.simulatedQuestionCount, 30)
    }

    func testSeeAndBinnenAreTwoPapersAndNavigationIsNotSimulated() throws {
        let result = papers(.seeBinnenAM, .none)
        XCTAssertEqual(result.map(\.title), ["Prüfungsbogen See", "Prüfungsbogen Binnen"])
        XCTAssertEqual(result.map(\.minutes), [60, 35])
        let see = result[0]
        XCTAssertEqual(see.parts.map(\.id), ["basis", "see", "navigation"])
        XCTAssertEqual(see.partsOutsideApp.map(\.id), ["navigation"])
        XCTAssertEqual(see.simulatedQuestionCount, 30)
        XCTAssertEqual(result[1].parts.map(\.id), ["binnen"])
    }

    func testSailingOnlyBlockHasNoPassMarkAndExcludesEngineQuestions() throws {
        let paper = try XCTUnwrap(papers(.binnenS, .none).first)
        let block = try XCTUnwrap(paper.parts.first)
        XCTAssertEqual(block.id, "ohneMotor")
        XCTAssertEqual(block.count, 25)
        XCTAssertNil(block.passMark)
        XCTAssertEqual(block.catalogParts, [.basis, .binnen, .segeln])
        XCTAssertTrue(block.excludesMotorQuestions)
    }

    func testConversionHasNoPapers() {
        XCTAssertTrue(papers(.binnenAM, .seeBinnenSBefore2012).isEmpty)
        let (model, _) = makeModel(.binnenAM, .seeBinnenSBefore2012)
        XCTAssertTrue(model.examPapers.isEmpty)
    }

    // MARK: Drawing questions

    func testExamDrawsTheRightNumberFromTheRightParts() throws {
        let (model, _) = makeModel(.binnenAMS)
        let paper = try XCTUnwrap(model.examPapers.first)
        let exam = try XCTUnwrap(model.startExam(paper))
        XCTAssertIdentical(model.activeExam, exam)
        XCTAssertEqual(exam.items.count, 37)
        XCTAssertEqual(exam.items.filter { $0.partID == "basis" }.count, 7)
        XCTAssertEqual(exam.items.filter { $0.partID == "binnen" }.count, 23)
        XCTAssertEqual(exam.items.filter { $0.partID == "segeln" }.count, 7)
        XCTAssertTrue(exam.items.filter { $0.partID == "basis" }.allSatisfy { $0.question.topic == "Basisfragen" })
        XCTAssertEqual(Set(exam.items.map(\.id)).count, exam.items.count, "no question twice")
        // Like an exam sheet: part by part, ordered by number inside a part.
        let basisNumbers = exam.items.filter { $0.partID == "basis" }.map(\.question.number)
        XCTAssertEqual(basisNumbers, basisNumbers.sorted())
    }

    func testSailingOnlyExamLeavesOutEngineQuestions() throws {
        let (model, _) = makeModel(.binnenS)
        let exam = try XCTUnwrap(model.startExam(try XCTUnwrap(model.examPapers.first)))
        XCTAssertEqual(exam.items.count, 25)
        XCTAssertFalse(exam.items.contains { $0.question.isMotorQuestion })
        XCTAssertFalse(exam.items.contains { $0.question.topic == "Spezifische Fragen See" })
    }

    // MARK: Scoring

    func testSubmitScoresPartsAndRecordsAnsweredQuestions() throws {
        let (model, store) = makeModel(.binnenAM)
        let exam = try XCTUnwrap(model.startExam(try XCTUnwrap(model.examPapers.first)))

        // Answer everything correctly except two Basis questions (one wrong, one unanswered).
        let basis = exam.items.filter { $0.partID == "basis" }
        for (index, item) in exam.items.enumerated() {
            exam.go(to: index)
            if item.id == basis[0].id { exam.select(1) } else if item.id != basis[1].id { exam.select(0) }
        }
        XCTAssertEqual(exam.unansweredCount, 1)

        let result = exam.submit()
        XCTAssertEqual(result.parts.map(\.correct), [5, 23])
        XCTAssertEqual(result.parts.map(\.total), [7, 23])
        XCTAssertEqual(result.passed, true, "5 of 7 Basis is enough")
        XCTAssertEqual(result.notSimulated, [])
        XCTAssertEqual(Set(exam.missedQuestionIDs), [basis[0].id, basis[1].id])

        // Answered questions count in the bins, the unanswered one does not.
        XCTAssertEqual(model.progress.bin(for: basis[0].id), .wrong)
        XCTAssertEqual(model.progress.bin(for: basis[1].id), .notAnswered)
        XCTAssertEqual(model.progress.bin(for: basis[2].id), .correct1)

        // Stored in the history and persisted; submitting again changes nothing.
        XCTAssertEqual(exam.submit(), result)
        XCTAssertEqual(model.progress.examResults, [result])
        XCTAssertEqual(store.snapshot.examResults, [result])
        XCTAssertEqual(model.progress.progress(for: basis[2].id).totalAttempts, 1)

        // No more changes after submitting.
        exam.go(to: 0)
        exam.select(3)
        XCTAssertEqual(exam.selections[basis[0].id], 1)
    }

    func testMissingThePassMarkInOnePartFails() {
        let failed = ExamResult(
            id: UUID(), date: Date(), licenceTitle: "Binnen AM", paperTitle: "Prüfungsbogen Binnen",
            parts: [ExamPartResult(title: "Basisfragen", correct: 4, total: 7, passMark: 5),
                    ExamPartResult(title: "Spezifische Fragen Binnen", correct: 23, total: 23, passMark: 18)],
            notSimulated: [], secondsUsed: 100, timeLimitSeconds: 2700
        )
        XCTAssertEqual(failed.passed, false)
        XCTAssertEqual(failed.correct, 27)

        let unknown = ExamResult(
            id: UUID(), date: Date(), licenceTitle: "Binnen S", paperTitle: "Prüfungsbogen Binnen",
            parts: [ExamPartResult(title: "Ohne Motorfragen", correct: 25, total: 25, passMark: nil)],
            notSimulated: [], secondsUsed: 100, timeLimitSeconds: 2100
        )
        XCTAssertNil(unknown.passed)
    }

    func testTimeLimit() throws {
        let (model, _) = makeModel(.binnenAM)
        let paper = try XCTUnwrap(model.examPapers.first)
        let start = Date(timeIntervalSince1970: 1_000_000)
        let exam = ExamSession(paper: paper, licenceTitle: "Binnen AM", items: [], progress: model.progress, startedAt: start)
        XCTAssertEqual(exam.remaining(at: start), 45 * 60)
        XCTAssertEqual(exam.remaining(at: start.addingTimeInterval(600)), 35 * 60)
        XCTAssertEqual(exam.remaining(at: start.addingTimeInterval(4000)), 0)
        XCTAssertEqual(exam.submit(at: start.addingTimeInterval(4000)).secondsUsed, 45 * 60, "capped at the time limit")
    }

    func testResetClearsHistory() throws {
        let (model, _) = makeModel(.binnenAM)
        try XCTUnwrap(model.startExam(try XCTUnwrap(model.examPapers.first))).submit()
        XCTAssertEqual(model.progress.examResults.count, 1)
        model.resetProgress()
        XCTAssertTrue(model.progress.examResults.isEmpty)
    }

    // MARK: Trend

    /// History as stored: newest first.
    private func history(_ scores: [(paper: String, correct: Int, total: Int)]) -> [ExamResult] {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        return scores.enumerated().map { index, score in
            ExamResult(
                id: UUID(), date: start.addingTimeInterval(Double(index) * 3600), licenceTitle: "See + Binnen AM",
                paperTitle: score.paper,
                parts: [ExamPartResult(title: "Teil", correct: score.correct, total: score.total, passMark: 18)],
                notSimulated: [], secondsUsed: 600, timeLimitSeconds: 3600
            )
        }.reversed()
    }

    func testTrendIsChronologicalWithPercentAndVerdict() {
        let results = history([("Prüfungsbogen Binnen", 15, 20), ("Prüfungsbogen Binnen", 19, 20)])
        let trend = ExamTrend(results: results)
        XCTAssertEqual(trend.points.map(\.attempt), [1, 2])
        XCTAssertEqual(trend.points.map(\.percent), [75, 95])
        XCTAssertEqual(trend.points.map(\.passed), [false, true])
        XCTAssertEqual(trend.passedCount, 1)
        XCTAssertEqual(trend.recentAverage, 85)
        XCTAssertEqual(trend.change, 20)
    }

    func testTrendFiltersByPaperAndLimits() {
        let results = history([
            ("Prüfungsbogen See", 20, 30), ("Prüfungsbogen Binnen", 18, 23), ("Prüfungsbogen See", 27, 30),
        ])
        XCTAssertEqual(ExamTrend.paperTitles(in: results), ["Prüfungsbogen See", "Prüfungsbogen Binnen"])
        let see = ExamTrend(results: results, paperTitle: "Prüfungsbogen See")
        XCTAssertEqual(see.points.map(\.attempt), [1, 2])
        XCTAssertEqual(see.points.map(\.percent).map { $0.rounded() }, [67, 90])
        XCTAssertEqual(ExamTrend(results: results, limit: 2).points.map(\.paperTitle), ["Prüfungsbogen Binnen", "Prüfungsbogen See"])
        XCTAssertEqual(ExamTrend.shortTitle("Prüfungsbogen See"), "See")
    }

    func testTrendChangeComparesLatestAttemptsWithTheOnesBefore() throws {
        // Seven attempts: the last three (80, 90, 100) against the three before (50, 60, 70).
        let scores = [40, 50, 60, 70, 80, 90, 100].map { (paper: "Prüfungsbogen Binnen", correct: $0, total: 100) }
        let trend = ExamTrend(results: history(scores))
        XCTAssertEqual(try XCTUnwrap(trend.change), 30, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(trend.recentAverage), 80, accuracy: 0.001)
        XCTAssertNil(ExamTrend(results: history([("Prüfungsbogen See", 20, 30)])).change, "one attempt has no trend")
    }

    func testTrendAxisTicksAreWholeAttempts() {
        let scores = Array(repeating: (paper: "Prüfungsbogen See", correct: 20, total: 30), count: 14)
        XCTAssertEqual(ExamTrend(results: history(scores)).axisTicks(), [1, 4, 7, 10, 13])
        XCTAssertEqual(ExamTrend(results: history(Array(scores.prefix(3)))).axisTicks(), [1, 2, 3])
        XCTAssertEqual(ExamTrend(results: []).axisTicks(), [])
    }

    func testOlderSnapshotWithoutExamHistoryDecodes() throws {
        let snapshot = try JSONDecoder().decode(ProgressSnapshot.self, from: Data(#"{ "progress": {} }"#.utf8))
        XCTAssertTrue(snapshot.examResults.isEmpty)
    }
}
