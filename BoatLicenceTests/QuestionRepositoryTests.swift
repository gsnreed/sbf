import XCTest
@testable import BoatLicence

final class QuestionRepositoryTests: XCTestCase {
    private let repository = QuestionRepository()

    // MARK: Bundled catalogue (SBF Binnen, August 2023)

    func testBundledCatalogueLoads() throws {
        let result = try repository.loadBundled(bundle: Bundle(for: AppModelAnchor.self))
        XCTAssertEqual(result.questions.count, 300)
        XCTAssertEqual(result.skippedCount, 0)

        let ids = result.questions.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count, "IDs must be unique")
        XCTAssertEqual(result.questions.map(\.number), Array(1...300), "Numbers 1–300 in order")

        for question in result.questions {
            XCTAssertEqual(question.answers.count, 4, question.id)
            XCTAssertEqual(Set(question.answers).count, 4, "Answers must differ: \(question.id)")
            // In the official catalogue answer a is always correct; the app shuffles the display order.
            XCTAssertEqual(question.correctAnswer, 0, question.id)
        }
    }

    func testCatalogueTopicsMatchTheOfficialSections() throws {
        let questions = try repository.loadBundled(bundle: Bundle(for: AppModelAnchor.self)).questions
        XCTAssertEqual(
            QuestionRepository.topics(in: questions),
            ["Basisfragen", "Spezifische Fragen Binnen", "Spezifische Fragen Segeln"]
        )
        XCTAssertEqual(questions.filter { $0.topic == "Basisfragen" }.map(\.number), Array(1...72))
        XCTAssertEqual(questions.filter { $0.topic == "Spezifische Fragen Binnen" }.map(\.number), Array(73...253))
        XCTAssertEqual(questions.filter { $0.topic == "Spezifische Fragen Segeln" }.map(\.number), Array(254...300))
    }

    func testSoundSignalsAreWrittenAsText() throws {
        let questions = try repository.loadBundled(bundle: Bundle(for: AppModelAnchor.self)).questions
        XCTAssertTrue(questions[3].question.contains("(•)"), "Q4: short tone")
        XCTAssertTrue(questions[4].question.contains("(-)"), "Q5: long tone")
        XCTAssertTrue(questions[161].question.hasSuffix("(- •)"), "Q162")
        XCTAssertTrue(questions[166].question.hasSuffix("(- - - • •)"), "Q167")
    }

    func testEveryReferencedImageOrPlaceholderExists() throws {
        let bundle = Bundle(for: AppModelAnchor.self)
        let questions = try repository.loadBundled(bundle: bundle).questions
        let withImages = questions.filter { $0.image != nil }
        XCTAssertFalse(withImages.isEmpty)
        for question in withImages {
            XCTAssertNotNil(QuestionImageLoader.resolve(named: question.image!, bundle: bundle), question.image!)
        }
    }

    func testMissingImageReturnsNil() {
        XCTAssertNil(QuestionImageLoader.image(named: "does_not_exist.png", bundle: Bundle(for: AppModelAnchor.self)))
        XCTAssertNil(QuestionImageLoader.image(named: "   "))
    }

    // MARK: Lenient decoding

    func testMissingOptionalFieldsUseDefaults() throws {
        let json = """
        { "questions": [
          { "id": "a", "question": "Q?", "answers": ["1", "2", "3", "4"], "correctAnswer": 1 }
        ] }
        """
        let question = try XCTUnwrap(repository.decode(Data(json.utf8)).questions.first)
        XCTAssertEqual(question.topic, Question.defaultTopic)
        XCTAssertEqual(question.number, 1, "Missing number falls back to position")
        XCTAssertNil(question.explanation)
        XCTAssertNil(question.image)
    }

    func testEmptyStringsAndNullBecomeNil() throws {
        let json = """
        { "questions": [
          { "id": "a", "number": 7, "topic": "  ", "question": "Q?", "answers": ["1", "2", "3", "4"],
            "correctAnswer": 0, "explanation": "", "image": "" },
          { "id": "b", "number": 8, "topic": "Weather", "question": "Q2?", "answers": ["1", "2", "3", "4"],
            "correctAnswer": 3, "explanation": null, "image": null }
        ] }
        """
        let questions = try repository.decode(Data(json.utf8)).questions
        XCTAssertEqual(questions.count, 2)
        XCTAssertEqual(questions[0].topic, Question.defaultTopic)
        XCTAssertNil(questions[0].explanation)
        XCTAssertNil(questions[0].image)
        XCTAssertNil(questions[1].explanation)
        XCTAssertNil(questions[1].image)
        XCTAssertEqual(questions[1].number, 8)
    }

    func testInvalidEntriesAreSkippedNotFatal() throws {
        let json = """
        { "questions": [
          { "id": "ok", "question": "Q?", "answers": ["1", "2", "3", "4"], "correctAnswer": 0 },
          { "id": "badIndex", "question": "Q?", "answers": ["1", "2", "3", "4"], "correctAnswer": 4 },
          { "id": "noAnswers", "question": "Q?", "answers": [], "correctAnswer": 0 },
          { "id": "missingQuestion", "answers": ["1", "2"], "correctAnswer": 0 },
          { "id": "ok", "question": "Duplicate id", "answers": ["1", "2", "3", "4"], "correctAnswer": 0 }
        ] }
        """
        let result = try repository.decode(Data(json.utf8))
        XCTAssertEqual(result.questions.map(\.id), ["ok"])
        XCTAssertEqual(result.skippedCount, 4)
    }

    func testNoValidQuestionsThrows() {
        XCTAssertThrowsError(try repository.decode(Data(#"{ "questions": [] }"#.utf8))) { error in
            XCTAssertEqual(error as? QuestionRepository.LoadError, .noValidQuestions)
        }
    }

    func testMalformedJSONThrows() {
        XCTAssertThrowsError(try repository.decode(Data("{".utf8)))
    }

    func testMissingResourceThrows() {
        XCTAssertThrowsError(try repository.loadBundled(bundle: Bundle(for: AppModelAnchor.self), resource: "nope")) { error in
            XCTAssertEqual(error as? QuestionRepository.LoadError, .fileNotFound("nope.json"))
        }
    }
}

/// A class from the app module, used to find the app bundle from tests.
typealias AppModelAnchor = AppModel
