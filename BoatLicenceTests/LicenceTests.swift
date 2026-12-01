import XCTest
@testable import BoatLicence

final class LicenceTests: XCTestCase {

    /// A small catalogue with the official topic names; one engine question in Basis and Binnen.
    private let catalogue: [Question] = [
        Question(id: "b1", number: 1, topic: "Basisfragen", question: "?", answers: ["a", "b"], correctAnswer: 0),
        Question(id: "b2", number: 2, topic: "Basisfragen", question: "?", answers: ["a", "b"], correctAnswer: 0, isMotorQuestion: true),
        Question(id: "i1", number: 73, topic: "Spezifische Fragen Binnen", question: "?", answers: ["a", "b"], correctAnswer: 0),
        Question(id: "i2", number: 74, topic: "Spezifische Fragen Binnen", question: "?", answers: ["a", "b"], correctAnswer: 0, isMotorQuestion: true),
        Question(id: "s1", number: 254, topic: "Spezifische Fragen Segeln", question: "?", answers: ["a", "b"], correctAnswer: 0),
        Question(id: "e1", number: 73, topic: "Spezifische Fragen See", question: "?", answers: ["a", "b"], correctAnswer: 0),
        Question(id: "x1", number: 301, topic: "Eigene Fragen", question: "?", answers: ["a", "b"], correctAnswer: 0),
    ]

    private func ids(_ target: TargetLicence, _ owned: OwnedLicence) -> Set<String> {
        Set(AppModel.pool(from: catalogue, for: LicenceSelection(target: target, owned: owned)).map(\.id))
    }

    // MARK: Table

    func testEveryTargetOffersNoLicenceFirst() {
        for target in TargetLicence.allCases {
            XCTAssertEqual(ExamTable.ownedOptions(for: target).first, OwnedLicence.none, target.title)
        }
    }

    func testEveryRowIsUniqueAndTotalsMatchTheOverview() {
        var seen = Set<String>()
        for row in ExamTable.rows {
            XCTAssertTrue(seen.insert("\(row.target)-\(row.owned)").inserted, "duplicate row \(row.target) / \(row.owned)")
            switch row.outcome {
            case .conversionOnly:
                XCTAssertNil(row.listedTotal)
            case .exam(let requirement):
                XCTAssertEqual(requirement.totalQuestions, row.listedTotal, "\(row.target.title) / \(row.owned.title)")
                XCTAssertFalse(requirement.minutes.isEmpty)
            }
        }
        XCTAssertEqual(ExamTable.rows.count, 25)
    }

    func testOwnedOptionsFollowTheOverview() {
        XCTAssertEqual(ExamTable.ownedOptions(for: .seeBinnenAMS), [.none])
        XCTAssertEqual(ExamTable.ownedOptions(for: .binnenAM),
                       [.none, .seeBinnenSBefore2012, .seeBinnenSAfter2012, .see, .binnenSBefore2012, .binnenSAfter2012])
        XCTAssertEqual(ExamTable.ownedOptions(for: .binnenS),
                       [.none, .seeBinnenAMSKS, .seeBinnenAM, .seeSKS, .see, .binnenAM])
    }

    func testExamDetails() {
        guard case .exam(let r) = ExamTable.outcome(for: LicenceSelection(target: .seeBinnenAMS, owned: .none)) else {
            return XCTFail("expected an exam")
        }
        XCTAssertEqual(r.totalQuestions, 69)
        XCTAssertEqual(r.timeText, "60 + 45 Min.")
        XCTAssertEqual(r.missingSections, [.navigation])
        XCTAssertEqual(ExamTable.outcome(for: LicenceSelection(target: .binnenAM, owned: .seeBinnenSBefore2012)), .conversionOnly)
    }

    // MARK: Question pool

    func testDefaultSelectionUsesWholeCatalogue() {
        XCTAssertEqual(LicenceSelection.default, LicenceSelection(target: .seeBinnenAMS, owned: .none))
        XCTAssertEqual(ids(.seeBinnenAMS, .none), Set(catalogue.map(\.id)))
    }

    func testBinnenAMSLeavesOutSee() {
        XCTAssertEqual(ids(.binnenAMS, .none), ["b1", "b2", "i1", "i2", "s1", "x1"])
    }

    func testBinnenAMLeavesOutSailing() {
        XCTAssertEqual(ids(.binnenAM, .none), ["b1", "b2", "i1", "i2", "x1"])
    }

    func testOnlyBasicQuestionsWithOldSailingLicence() {
        XCTAssertEqual(ids(.binnenAM, .binnenSBefore2012), ["b1", "b2", "x1"])
    }

    func testSeeUsesBasicAndSeeQuestions() {
        XCTAssertEqual(ids(.see, .none), ["b1", "b2", "e1", "x1"])
        // With a Binnen licence only the See part (and navigation, not in the app) remains.
        XCTAssertEqual(ids(.see, .binnenAM), ["e1", "x1"])
    }

    func testSailingOnlyLeavesOutMarkedEngineQuestions() {
        // "25 ohne Motorfragen (inkl. Basisteil)": Basis, Binnen and Segeln without engine questions.
        XCTAssertEqual(ids(.binnenS, .none), ["b1", "i1", "s1", "x1"])
        // "21 ohne Motorfragen" without the basic part.
        XCTAssertEqual(ids(.binnenS, .see), ["i1", "s1", "x1"])
        // See + Binnen S: the separate Basis part keeps its engine questions.
        XCTAssertEqual(ids(.seeBinnenS, .none), ["b1", "b2", "i1", "s1", "e1", "x1"])
    }

    func testConversionKeepsWholeCatalogue() {
        XCTAssertEqual(ids(.binnenS, .seeBinnenAMSKS), Set(catalogue.map(\.id)))
    }

    // MARK: AppModel and persistence

    func testChangingTargetUpdatesPoolAndResetsInvalidOwned() {
        let model = AppModel(questions: catalogue, progress: ProgressManager(store: InMemoryProgressStore()))
        XCTAssertEqual(model.questions.count, 7)

        model.setTarget(.binnenAM)
        model.setOwned(.binnenSBefore2012)
        XCTAssertEqual(Set(model.questions.map(\.id)), ["b1", "b2", "x1"])
        XCTAssertEqual(model.topics, ["Basisfragen", "Eigene Fragen"])

        // "Binnen S (vor 01.05.2012)" does not exist for the target "Binnen S".
        model.setTarget(.binnenS)
        XCTAssertEqual(model.licence, LicenceSelection(target: .binnenS, owned: .none))
        XCTAssertTrue(model.missingSections.isEmpty)

        model.setTarget(.see)
        XCTAssertEqual(model.missingSections, [.navigation])
    }

    func testLicenceIsPersistedAndSurvivesReset() {
        let store = InMemoryProgressStore()
        let model = AppModel(questions: catalogue, progress: ProgressManager(store: store))
        model.setLicence(LicenceSelection(target: .binnenAM, owned: .see))
        model.progress.recordAnswer(for: "i1", correct: true)
        model.resetProgress()

        let reopened = AppModel(questions: catalogue, progress: ProgressManager(store: store))
        XCTAssertEqual(reopened.licence, LicenceSelection(target: .binnenAM, owned: .see))
        XCTAssertEqual(Set(reopened.questions.map(\.id)), ["i1", "i2", "x1"])
        XCTAssertEqual(reopened.progress.bin(for: "i1"), .notAnswered)
    }

    func testOlderSnapshotWithoutLicenceUsesDefault() throws {
        let json = #"{ "progress": {}, "licence": { "target": "unknown", "owned": "none" } }"#
        let snapshot = try JSONDecoder().decode(ProgressSnapshot.self, from: Data(json.utf8))
        XCTAssertEqual(snapshot.licence, .default)
    }

    func testMotorFlagIsDecoded() throws {
        let json = #"{ "questions": [ { "id": "m", "question": "?", "answers": ["a", "b"], "correctAnswer": 0, "motor": true } ] }"#
        let question = try XCTUnwrap(QuestionRepository().decode(Data(json.utf8)).questions.first)
        XCTAssertTrue(question.isMotorQuestion)
    }
}
