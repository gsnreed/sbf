import Foundation
import Observation

/// A friendly message shown instead of starting an empty session.
struct EmptyNotice: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let message: String
    let systemImage: String
}

/// Root state of the app: the question catalogue, the progress manager and the active session.
@Observable
final class AppModel {
    /// The complete catalogue as loaded from `questions.json`.
    let allQuestions: [Question]
    /// The questions needed for the licence chosen in the settings; everything else in the app
    /// (bins, sessions, statistics, topics, search) works with this pool.
    private(set) var questions: [Question]
    private(set) var topics: [String]
    /// Number of entries in the JSON that were invalid and skipped.
    let skippedQuestionCount: Int
    let loadError: String?
    let progress: ProgressManager

    /// The session shown full-screen; `nil` when on the home screen.
    var activeSession: LearningSession? = nil
    /// The exam simulation shown full-screen.
    var activeExam: ExamSession? = nil
    var emptyNotice: EmptyNotice? = nil

    private let questionsByID: [String: Question]

    init(
        questions: [Question],
        skippedQuestionCount: Int = 0,
        loadError: String? = nil,
        progress: ProgressManager
    ) {
        let pool = AppModel.pool(from: questions, for: progress.licence)
        self.allQuestions = questions
        self.questions = pool
        self.topics = QuestionRepository.topics(in: pool)
        self.skippedQuestionCount = skippedQuestionCount
        self.loadError = loadError
        self.progress = progress
        self.questionsByID = Dictionary(questions.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// The app as it runs on device: bundled `questions.json` and progress saved on disk.
    static func live() -> AppModel {
        let progress = ProgressManager(store: FileProgressStore.makeDefault())
        do {
            let result = try QuestionRepository().loadBundled()
            return AppModel(questions: result.questions, skippedQuestionCount: result.skippedCount, progress: progress)
        } catch {
            return AppModel(questions: [], loadError: error.localizedDescription, progress: progress)
        }
    }

    /// In-memory model with some sample progress, for SwiftUI previews.
    static func preview() -> AppModel {
        let progress = ProgressManager(store: InMemoryProgressStore())
        let questions = (try? QuestionRepository().loadBundled().questions) ?? []
        for (index, question) in questions.enumerated() {
            switch index % 5 {
            case 1: progress.recordAnswer(for: question.id, correct: false)
            case 2: progress.recordAnswer(for: question.id, correct: true)
            case 3:
                progress.recordAnswer(for: question.id, correct: true)
                progress.recordAnswer(for: question.id, correct: true)
            case 4:
                for _ in 0..<3 { progress.recordAnswer(for: question.id, correct: true) }
            default: break
            }
        }
        return AppModel(questions: questions, progress: progress)
    }

    // MARK: Licence (settings)

    var licence: LicenceSelection { progress.licence }

    var examOutcome: ExamOutcome { ExamTable.outcome(for: licence) }

    /// Exam sections the chosen licence needs but the bundled catalogue does not contain.
    var missingSections: [ExamSection] {
        if case .exam(let requirement) = examOutcome { return requirement.missingSections }
        return []
    }

    /// Changes the target licence; an "already owned" choice that does not exist for the new
    /// target falls back to "Keinen SBF".
    func setTarget(_ target: TargetLicence) {
        var selection = licence
        selection.target = target
        if !ExamTable.ownedOptions(for: target).contains(selection.owned) {
            selection.owned = .none
        }
        setLicence(selection)
    }

    func setOwned(_ owned: OwnedLicence) {
        var selection = licence
        selection.owned = owned
        setLicence(selection)
    }

    func setLicence(_ selection: LicenceSelection) {
        progress.setLicence(selection)
        questions = AppModel.pool(from: allQuestions, for: selection)
        topics = QuestionRepository.topics(in: questions)
    }

    /// The questions relevant for a licence choice. Questions of topics outside the official
    /// catalogue are always kept; when no exam is needed (conversion) the whole catalogue stays.
    static func pool(from all: [Question], for selection: LicenceSelection) -> [Question] {
        guard case .exam(let requirement) = ExamTable.outcome(for: selection) else { return all }
        let parts = requirement.catalogParts
        return all.filter { question in
            guard let part = CatalogPart.part(forTopic: question.topic) else { return true }
            guard parts.contains(part) else { return false }
            return !(question.isMotorQuestion && requirement.excludesMotorQuestions(in: part))
        }
    }

    // MARK: Queries

    var statistics: LearningStatistics {
        LearningStatistics(questions: questions, progressFor: progress.progress(for:))
    }

    func statistics(forTopic topic: String) -> LearningStatistics {
        LearningStatistics(questions: questions(inTopic: topic), progressFor: progress.progress(for:))
    }

    func question(withID id: String) -> Question? {
        questionsByID[id]
    }

    func questions(inTopic topic: String) -> [Question] {
        questions.filter { $0.topic == topic }
    }

    func questions(inBin bin: LearningBin) -> [Question] {
        questions.filter { progress.bin(for: $0.id) == bin }
    }

    var bookmarkedQuestions: [Question] {
        questions.filter { progress.isBookmarked($0.id) }
    }

    /// Searches by question number (e.g. "12" or "#12") or by text.
    func search(_ text: String, in pool: [Question]? = nil) -> [Question] {
        let source = pool ?? questions
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return source }

        let numberQuery = query.hasPrefix("#") ? String(query.dropFirst()) : query
        let textMatches: (Question) -> Bool = { question in
            question.question.localizedCaseInsensitiveContains(query)
                || question.topic.localizedCaseInsensitiveContains(query)
                || question.id.localizedCaseInsensitiveContains(query)
        }

        if let number = Int(numberQuery) {
            let exact = source.filter { $0.number == number }
            let others = source.filter { $0.number != number && textMatches($0) }
            return exact + others
        }
        return source.filter(textMatches)
    }

    /// The questions a new session of the given mode contains, in presentation order.
    func sessionQuestions(for mode: SessionMode) -> [Question] {
        switch mode {
        case .sequential:
            return questions
        case .random:
            return questions.shuffled()
        case .bin(let bin):
            return questions(inBin: bin).shuffled()
        case .topic(let topic):
            return questions(inTopic: topic)
        case .bookmarks:
            return bookmarkedQuestions
        case .review(let ids):
            return ids.compactMap { questionsByID[$0] }
        }
    }

    // MARK: Sessions

    /// Starts a session. Shows a friendly notice instead if it would be empty.
    /// - Parameter questionID: for ordered modes, the question to start at.
    @discardableResult
    func startSession(_ mode: SessionMode, startingAt questionID: String? = nil) -> LearningSession? {
        let list = sessionQuestions(for: mode)
        guard !list.isEmpty else {
            emptyNotice = Self.emptyNotice(for: mode)
            return nil
        }
        let startIndex = questionID.flatMap { id in list.firstIndex { $0.id == id } } ?? 0
        let session = LearningSession(mode: mode, questions: list, startIndex: startIndex, progress: progress)
        session.saveState()
        activeSession = session
        return session
    }

    /// Restores the interrupted session, skipping questions that no longer exist in the database.
    @discardableResult
    func resumeSavedSession() -> LearningSession? {
        guard let saved = progress.savedSession else { return nil }
        let list = saved.questionIDs.compactMap { questionsByID[$0] }
        guard !list.isEmpty else {
            progress.clearSavedSession()
            return nil
        }
        let validIDs = Set(list.map(\.id))
        let answers = saved.answers.filter { validIDs.contains($0.key) }
        let index = saved.currentQuestionID.flatMap { id in list.firstIndex { $0.id == id } }
            ?? min(max(saved.currentIndex, 0), list.count - 1)
        let session = LearningSession(
            id: saved.id,
            mode: saved.mode,
            questions: list,
            startIndex: index,
            answers: answers,
            answerOrders: saved.answerOrders ?? [:],
            progress: progress
        )
        activeSession = session
        return session
    }

    func discardSavedSession() {
        progress.clearSavedSession()
    }

    /// Leaves the current session. Unfinished sessions stay resumable.
    func closeSession() {
        activeSession = nil
    }

    // MARK: Exam simulation

    /// The exam papers for the chosen licence (empty when only a conversion is needed).
    var examPapers: [ExamPaper] {
        if case .exam(let requirement) = examOutcome { return ExamRules.papers(for: requirement) }
        return []
    }

    /// Draws the questions for a paper at random from the matching catalogue parts, ordered like an
    /// exam sheet (part by part, by question number), and starts the simulation.
    @discardableResult
    func startExam(_ paper: ExamPaper) -> ExamSession? {
        var items: [ExamSession.Item] = []
        for part in paper.simulatedParts {
            let pool = allQuestions.filter { question in
                guard let catalogPart = CatalogPart.part(forTopic: question.topic),
                      part.catalogParts.contains(catalogPart)
                else { return false }
                return !(part.excludesMotorQuestions && question.isMotorQuestion)
            }
            let drawn = pool.shuffled().prefix(part.count).sorted { $0.number < $1.number }
            items += drawn.map { ExamSession.Item(question: $0, partID: part.id) }
        }
        guard !items.isEmpty else {
            emptyNotice = EmptyNotice(
                title: "Keine Prüfungsfragen",
                message: "Für diesen Prüfungsbogen sind keine Fragen in der App enthalten.",
                systemImage: "doc.text.magnifyingglass"
            )
            return nil
        }
        let exam = ExamSession(paper: paper, licenceTitle: licence.target.title, items: items, progress: progress)
        // A new exam replaces an interrupted one.
        exam.saveState()
        activeExam = exam
        return exam
    }

    /// Opens the interrupted exam again, paused, with its questions, answers and remaining time.
    /// If one of its questions no longer exists in the catalogue, the saved exam is dropped.
    @discardableResult
    func resumeSavedExam() -> ExamSession? {
        guard let saved = progress.savedExam else { return nil }
        let items = saved.items.compactMap { item in
            questionsByID[item.questionID].map { ExamSession.Item(question: $0, partID: item.partID) }
        }
        guard !items.isEmpty, items.count == saved.items.count else {
            progress.clearSavedExam()
            emptyNotice = EmptyNotice(
                title: "Simulation nicht mehr verfügbar",
                message: "Die unterbrochene Prüfungssimulation passt nicht mehr zum Fragenkatalog und wurde verworfen.",
                systemImage: "doc.text.magnifyingglass"
            )
            return nil
        }
        let exam = ExamSession(
            id: saved.id,
            paper: saved.paper,
            licenceTitle: saved.licenceTitle,
            items: items,
            answerOrders: saved.answerOrders,
            selections: saved.selections,
            currentIndex: saved.currentIndex,
            elapsed: saved.elapsedSeconds,
            paused: true,
            progress: progress
        )
        activeExam = exam
        return exam
    }

    func discardSavedExam() {
        progress.clearSavedExam()
    }

    /// Leaves the exam screen. An exam that has not been handed in is paused and stays resumable.
    func closeExam() {
        activeExam?.pause()
        activeExam = nil
    }

    /// Cancels the running exam without scoring it and without keeping it.
    func cancelExam() {
        activeExam?.discard()
        activeExam = nil
    }

    func resetProgress() {
        activeSession = nil
        progress.resetProgress()
    }

    private static func emptyNotice(for mode: SessionMode) -> EmptyNotice {
        switch mode {
        case .bin(.notAnswered):
            return EmptyNotice(
                title: "Alle Fragen beantwortet",
                message: "Du hast jede Frage mindestens einmal beantwortet. Übe mit den anderen Fächern weiter, um sie zu meistern.",
                systemImage: "checkmark.circle.fill"
            )
        case .bin(.wrong):
            return EmptyNotice(
                title: "Keine Fehler zu wiederholen",
                message: "Im Moment gibt es keine falsch beantworteten Fragen. Gute Fahrt!",
                systemImage: "sailboat.fill"
            )
        case .bin(.mastered):
            return EmptyNotice(
                title: "Noch nichts gemeistert",
                message: "Beantworte eine Frage dreimal hintereinander richtig, um sie zu meistern.",
                systemImage: "checkmark.seal"
            )
        case .bin(let bin):
            return EmptyNotice(
                title: "„\(bin.title)“ ist leer",
                message: "In diesem Fach liegen gerade keine Fragen. Übe weiter, dann wandern Fragen hierher.",
                systemImage: "tray"
            )
        case .bookmarks:
            return EmptyNotice(
                title: "Noch keine Fragen gemerkt",
                message: "Tippe beim Beantworten auf das Lesezeichen-Symbol, um eine Frage hier zu speichern.",
                systemImage: "bookmark"
            )
        default:
            return EmptyNotice(
                title: "Keine Fragen",
                message: "Hier gibt es keine Fragen zum Üben.",
                systemImage: "tray"
            )
        }
    }
}
