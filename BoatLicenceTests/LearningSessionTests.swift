import XCTest
@testable import BoatLicence

final class LearningSessionTests: XCTestCase {

    // MARK: Answering

    func testCannotAnswerSameQuestionTwice() throws {
        let (model, _) = TestData.makeModel()
        let session = try XCTUnwrap(model.startSession(.sequential))
        let question = try XCTUnwrap(session.currentQuestion)

        XCTAssertNotNil(session.answer(correct: true))
        XCTAssertNil(session.answer(correct: false), "Second answer must be ignored")
        XCTAssertEqual(model.progress.progress(for: question.id).totalAttempts, 1)
        XCTAssertEqual(model.progress.bin(for: question.id), .correct1)

        // Going back and trying again is also ignored.
        session.goToNext()
        session.goBack()
        XCTAssertNil(session.selectAnswer(question.correctAnswer))
        XCTAssertEqual(model.progress.progress(for: question.id).totalAttempts, 1)
    }

    // MARK: Answer shuffling

    func testAnswerOrderIsAPermutationAndShuffled() throws {
        let (model, _) = TestData.makeModel()
        let session = try XCTUnwrap(model.startSession(.sequential))
        var sawShuffledOrder = false
        for question in session.questions {
            let order = session.answerOrder(for: question)
            XCTAssertEqual(order.sorted(), [0, 1, 2, 3], question.id)
            if order != [0, 1, 2, 3] { sawShuffledOrder = true }
        }
        // 10 questions: the chance that none is shuffled is (1/24)^10.
        XCTAssertTrue(sawShuffledOrder)
    }

    func testSelectingAnswerUsesOriginalIndexRegardlessOfDisplayPosition() throws {
        let (model, _) = TestData.makeModel()
        let session = try XCTUnwrap(model.startSession(.sequential))
        let question = try XCTUnwrap(session.currentQuestion)
        let order = session.answerOrder(for: question)
        // The UI shows order[position] at each position; tap the position showing the correct answer.
        let position = try XCTUnwrap(order.firstIndex(of: question.correctAnswer))
        let answer = try XCTUnwrap(session.selectAnswer(order[position]))
        XCTAssertTrue(answer.wasCorrect)
        XCTAssertEqual(answer.selectedIndex, question.correctAnswer)
    }

    func testAnswerOrderSurvivesResume() throws {
        let (model, store) = TestData.makeModel()
        let session = try XCTUnwrap(model.startSession(.sequential))
        let orders = session.answerOrders
        model.closeSession()

        let reopened = AppModel(questions: TestData.questions, progress: ProgressManager(store: store))
        let resumed = try XCTUnwrap(reopened.resumeSavedSession())
        XCTAssertEqual(resumed.answerOrders, orders)
    }

    func testInvalidSavedAnswerOrderIsReplaced() {
        let question = TestData.questions[0]
        let orders = LearningSession.makeAnswerOrders(for: [question], keeping: [question.id: [0, 0, 1, 2]])
        XCTAssertEqual(orders[question.id]?.sorted(), [0, 1, 2, 3])
    }

    func testInvalidAnswerIndexIsIgnored() throws {
        let (model, _) = TestData.makeModel()
        let session = try XCTUnwrap(model.startSession(.sequential))
        XCTAssertNil(session.selectAnswer(4))
        XCTAssertNil(session.selectAnswer(-1))
        XCTAssertFalse(session.isCurrentAnswered)
    }

    func testAnswerRecordsBinTransition() throws {
        let (model, _) = TestData.makeModel()
        let id = TestData.questions[0].id
        model.progress.recordAnswer(for: id, correct: true)
        model.progress.recordAnswer(for: id, correct: true)

        let session = try XCTUnwrap(model.startSession(.sequential))
        let answer = try XCTUnwrap(session.answer(correct: true))
        XCTAssertEqual(answer.previousBin, .correct2)
        XCTAssertEqual(answer.newBin, .mastered)
        XCTAssertTrue(answer.reachedMastery)
        XCTAssertEqual(session.celebrationQuestionID, id)
    }

    func testWrongAnswerOnMasteredQuestionMovesToWrong() throws {
        let (model, _) = TestData.makeModel()
        let id = TestData.questions[0].id
        for _ in 0..<3 { model.progress.recordAnswer(for: id, correct: true) }

        let session = try XCTUnwrap(model.startSession(.bin(.mastered)))
        let answer = try XCTUnwrap(session.answer(correct: false))
        XCTAssertEqual(answer.previousBin, .mastered)
        XCTAssertEqual(answer.newBin, .wrong)
        XCTAssertEqual(model.progress.bin(for: id), .wrong)
    }

    // MARK: Modes

    func testSequentialModeUsesDatabaseOrder() throws {
        let (model, _) = TestData.makeModel()
        let session = try XCTUnwrap(model.startSession(.sequential))
        XCTAssertEqual(session.questions.map(\.id), TestData.questions.map(\.id))
        XCTAssertEqual(session.position, 1)
        XCTAssertEqual(session.count, 10)
    }

    func testRandomModeContainsEveryQuestionOnce() throws {
        let (model, _) = TestData.makeModel()
        let session = try XCTUnwrap(model.startSession(.random))
        XCTAssertEqual(session.questions.count, TestData.questions.count)
        XCTAssertEqual(Set(session.questions.map(\.id)), Set(TestData.questions.map(\.id)))
    }

    func testTopicModeContainsOnlyTopicAndStartsAtSelectedQuestion() throws {
        let (model, _) = TestData.makeModel()
        let session = try XCTUnwrap(model.startSession(.topic("Buoyage"), startingAt: "t006"))
        XCTAssertEqual(session.questions.map(\.id), ["t005", "t006", "t007"])
        XCTAssertEqual(session.currentQuestion?.id, "t006")
    }

    func testBinModeContainsOnlyQuestionsFromThatBin() throws {
        let (model, _) = TestData.makeModel()
        model.progress.recordAnswer(for: "t001", correct: false)
        model.progress.recordAnswer(for: "t002", correct: false)
        model.progress.recordAnswer(for: "t003", correct: true)

        let session = try XCTUnwrap(model.startSession(.bin(.wrong)))
        XCTAssertEqual(Set(session.questions.map(\.id)), ["t001", "t002"])

        let unanswered = try XCTUnwrap(model.startSession(.bin(.notAnswered)))
        XCTAssertEqual(unanswered.questions.count, 7)
    }

    func testQuestionChangingBinDoesNotReappearInSession() throws {
        let (model, _) = TestData.makeModel()
        model.progress.recordAnswer(for: "t001", correct: false)
        model.progress.recordAnswer(for: "t002", correct: false)

        let session = try XCTUnwrap(model.startSession(.bin(.wrong)))
        var seen: [String] = []
        while !session.isFinished {
            if let id = session.currentQuestion?.id { seen.append(id) }
            session.answer(correct: true)   // moves the question out of Wrong Answered
            session.goToNext()
        }
        XCTAssertEqual(seen.count, 2)
        XCTAssertEqual(Set(seen).count, 2, "No question appears twice")
        XCTAssertEqual(model.questions(inBin: .wrong).count, 0)
        XCTAssertEqual(model.questions(inBin: .correct1).count, 2)
    }

    func testEmptyBinShowsNoticeInsteadOfSession() {
        let (model, _) = TestData.makeModel()
        XCTAssertNil(model.startSession(.bin(.mastered)))
        XCTAssertNil(model.activeSession)
        XCTAssertNotNil(model.emptyNotice)
    }

    func testEmptyBookmarksShowsNotice() {
        let (model, _) = TestData.makeModel()
        XCTAssertNil(model.startSession(.bookmarks))
        XCTAssertNotNil(model.emptyNotice)

        model.progress.toggleBookmark("t004")
        let session = model.startSession(.bookmarks)
        XCTAssertEqual(session?.questions.map(\.id), ["t004"])
    }

    // MARK: Summary & resume

    func testSummaryCountsAndReviewMistakes() throws {
        let (model, _) = TestData.makeModel()
        let session = try XCTUnwrap(model.startSession(.topic("Navigation")))
        session.answer(correct: true); session.goToNext()
        session.answer(correct: false); session.goToNext()
        session.goToNext() // skip
        session.answer(correct: false); session.goToNext()

        XCTAssertTrue(session.isFinished)
        let summary = session.summary
        XCTAssertEqual(summary.totalQuestions, 4)
        XCTAssertEqual(summary.answered, 3)
        XCTAssertEqual(summary.correct, 1)
        XCTAssertEqual(summary.incorrect, 2)
        XCTAssertEqual(summary.skipped, 1)
        XCTAssertEqual(summary.incorrectQuestionIDs, ["t002", "t004"])

        let review = try XCTUnwrap(model.startSession(.review(summary.incorrectQuestionIDs)))
        XCTAssertEqual(review.questions.map(\.id), ["t002", "t004"])
    }

    func testInterruptedSessionCanBeResumed() throws {
        let (model, store) = TestData.makeModel()
        let session = try XCTUnwrap(model.startSession(.sequential))
        session.answer(correct: true); session.goToNext()
        session.answer(correct: false); session.goToNext()
        model.closeSession()

        // Reopen the app with the same stored data.
        let reopened = AppModel(questions: TestData.questions, progress: ProgressManager(store: store))
        let saved = try XCTUnwrap(reopened.progress.savedSession)
        XCTAssertEqual(saved.answeredCount, 2)

        let resumed = try XCTUnwrap(reopened.resumeSavedSession())
        XCTAssertEqual(resumed.id, session.id)
        XCTAssertEqual(resumed.currentQuestion?.id, "t003")
        XCTAssertEqual(resumed.answeredCount, 2)
        XCTAssertFalse(resumed.isCurrentAnswered)
        resumed.goBack()
        XCTAssertTrue(resumed.isCurrentAnswered, "Earlier answers are restored")
    }

    func testFinishedSessionIsNoLongerResumable() throws {
        let (model, _) = TestData.makeModel()
        let session = try XCTUnwrap(model.startSession(.topic("Safety")))
        XCTAssertNotNil(model.progress.savedSession)
        while !session.isFinished {
            session.answer(correct: true)
            session.goToNext()
        }
        XCTAssertNil(model.progress.savedSession)
    }

    func testResumeSkipsQuestionsRemovedFromDatabase() throws {
        let (model, store) = TestData.makeModel()
        let session = try XCTUnwrap(model.startSession(.sequential, startingAt: "t002"))
        session.answer(correct: true)
        model.closeSession()

        // The database is replaced and t002 no longer exists.
        let reduced = TestData.questions.filter { $0.id != "t002" }
        let reopened = AppModel(questions: reduced, progress: ProgressManager(store: store))
        let resumed = try XCTUnwrap(reopened.resumeSavedSession())
        XCTAssertEqual(resumed.count, 9)
        XCTAssertFalse(resumed.questions.contains { $0.id == "t002" })
        XCTAssertEqual(resumed.answeredCount, 0)
    }
}
