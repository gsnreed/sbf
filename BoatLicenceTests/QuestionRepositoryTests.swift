import XCTest
@testable import BoatLicence

final class QuestionRepositoryTests: XCTestCase {
    private let repository = QuestionRepository()

    // MARK: Bundled catalogues (SBF Binnen and SBF See, August 2023)

    func testBundledCatalogueLoads() throws {
        let result = try repository.loadBundled(bundle: Bundle(for: AppModelAnchor.self))
        // Binnen 1–300 plus See 73–285 (the Basisfragen 1–72 are shared).
        XCTAssertEqual(result.questions.count, 300 + 213)
        XCTAssertEqual(result.skippedCount, 0)

        let ids = result.questions.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count, "IDs must be unique")
        let binnen = result.questions.filter { $0.id.hasPrefix("sbf-") }
        XCTAssertEqual(binnen.map(\.number), Array(1...300), "Binnen numbers 1–300 in order")
        let see = result.questions.filter { $0.id.hasPrefix("see-") }
        XCTAssertEqual(see.map(\.number), Array(73...285), "See numbers 73–285 in order")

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
            ["Basisfragen", "Spezifische Fragen Binnen", "Spezifische Fragen Segeln", "Spezifische Fragen See"]
        )
        XCTAssertEqual(questions.filter { $0.topic == "Basisfragen" }.map(\.number), Array(1...72))
        XCTAssertEqual(questions.filter { $0.topic == "Spezifische Fragen Binnen" }.map(\.number), Array(73...253))
        XCTAssertEqual(questions.filter { $0.topic == "Spezifische Fragen Segeln" }.map(\.number), Array(254...300))
        XCTAssertEqual(questions.filter { $0.topic == "Spezifische Fragen See" }.map(\.number), Array(73...285))
    }

    func testEngineQuestionsAreMarked() throws {
        let questions = try repository.loadBundled(bundle: Bundle(for: AppModelAnchor.self)).questions
        let motor = questions.filter(\.isMotorQuestion)
        // The app's own classification (the official catalogue has no marking), see Motorfragen.md.
        XCTAssertEqual(motor.map(\.number), [14, 15, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 59,
                                             73, 78, 79, 80, 86, 135, 142, 214, 221, 222, 223, 224, 225])
        XCTAssertTrue(motor.allSatisfy { $0.id.hasPrefix("sbf-") })
        XCTAssertTrue(motor.allSatisfy { $0.topic == "Basisfragen" || $0.topic == "Spezifische Fragen Binnen" })

        // Sail-only learners still learn the rules towards motor vessels.
        let byID = Dictionary(uniqueKeysWithValues: questions.map { ($0.id, $0) })
        XCTAssertEqual(byID["sbf-140"]?.isMotorQuestion, false)
        XCTAssertEqual(byID["sbf-157"]?.isMotorQuestion, false)
    }

    func testSoundSignalsAreWrittenAsText() throws {
        let questions = try repository.loadBundled(bundle: Bundle(for: AppModelAnchor.self)).questions
        XCTAssertTrue(questions[3].question.contains("(•)"), "Q4: short tone")
        XCTAssertTrue(questions[4].question.contains("(—)"), "Q5: long tone")
        XCTAssertTrue(questions[161].question.hasSuffix("(— •)"), "Q162")
        XCTAssertTrue(questions[166].question.hasSuffix("(— — — • •)"), "Q167")

        let see = Dictionary(uniqueKeysWithValues: questions.map { ($0.id, $0) })
        XCTAssertTrue(try XCTUnwrap(see["see-116"]).question.contains("(—)"), "See 116")
        XCTAssertTrue(try XCTUnwrap(see["see-282"]).question.hasSuffix("(• • • — — — • • •)"), "See 282: SOS")
        let distress = try XCTUnwrap(see["see-279"]).answers
        XCTAssertTrue(distress[0].contains("(• • • — — — • • •)"), "See 279 a: SOS")
        XCTAssertTrue(distress[3].contains("(— — — • • • — — —)"), "See 279 d: wrong signal")
    }

    func testEveryReferencedImageExistsAsVectorImage() throws {
        let bundle = Bundle(for: AppModelAnchor.self)
        let questions = try repository.loadBundled(bundle: bundle).questions
        let withImages = questions.filter { $0.image != nil }
        // 65 Binnen images and 58 See images, all drawn as SVG in the asset catalogue.
        XCTAssertEqual(withImages.count, 65 + 58)
        for question in withImages {
            let resolved = QuestionImageLoader.resolve(named: question.image!, bundle: bundle)
            XCTAssertNotNil(resolved, question.image!)
            XCTAssertEqual(resolved?.isPlaceholder, false, "\(question.image!) should not fall back to a PDF template")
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
