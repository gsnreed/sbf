import Foundation

// Exam simulation: the theoretical exam for the chosen licence, split into exam papers
// ("Prüfungsbogen") and parts with a minimum number of correct answers.

/// One part of an exam paper, e.g. 7 Basisfragen of which at least 5 must be correct.
struct ExamPart: Codable, Equatable, Identifiable {
    let id: String
    let title: String
    let count: Int
    /// Minimum number of correct answers; `nil` when no pass mark is stored for this part.
    let passMark: Int?
    /// Catalogue parts the questions are drawn from; empty when the part is not in the app (navigation).
    let catalogParts: [CatalogPart]
    let excludesMotorQuestions: Bool

    var isInApp: Bool { !catalogParts.isEmpty }
}

/// One exam paper with its own time limit. Licences with two times ("60 + 35") have two papers.
struct ExamPaper: Codable, Equatable, Identifiable {
    let id: String
    let title: String
    let minutes: Int
    let parts: [ExamPart]

    var simulatedParts: [ExamPart] { parts.filter(\.isInApp) }
    var simulatedQuestionCount: Int { simulatedParts.reduce(0) { $0 + $1.count } }
    var partsOutsideApp: [ExamPart] { parts.filter { !$0.isInApp } }
}

enum ExamRules {
    /// Minimum correct answers per part.
    /// - SpFV Anlage 3: four answer options, exactly one correct, one point per correct answer.
    /// - SpFV § 8 (6): every exam part has to be passed (within one year).
    /// - The pass marks themselves are not in the SpFV but in the guidelines of the licensing
    ///   associations (DMYV/DSV). Basis 5 of 7, spezifische Fragen See/Binnen 18 of 23 and
    ///   Navigationsaufgabe 7 of 9 are the values given consistently by training material.
    /// - Segeln 5 of 7 follows the same scheme but is not confirmed by a source.
    /// - The blocks "ohne Motorfragen" (Binnen S) have no stored pass mark.
    static func passMark(for section: ExamSection, count: Int) -> Int? {
        switch (section, count) {
        case (.basis, 7): return 5
        case (.see, 23), (.binnen, 23): return 18
        case (.navigation, 9): return 7
        case (.segeln, 7): return 5
        default: return nil
        }
    }

    static func papers(for requirement: ExamRequirement) -> [ExamPaper] {
        func part(_ section: ExamSection) -> ExamPart? {
            guard let count = requirement.sections[section] else { return nil }
            return ExamPart(
                id: section.rawValue,
                title: section.title,
                count: count,
                passMark: passMark(for: section, count: count),
                catalogParts: section.catalogPart.map { [$0] } ?? [],
                excludesMotorQuestions: false
            )
        }

        var withoutMotor: ExamPart? = nil
        if let count = requirement.withoutMotor {
            var parts: [CatalogPart] = [.binnen, .segeln]
            if requirement.withoutMotorIncludesBasis { parts.insert(.basis, at: 0) }
            withoutMotor = ExamPart(
                id: "ohneMotor",
                title: requirement.withoutMotorIncludesBasis
                    ? "Basis, Binnen und Segeln ohne Motorfragen"
                    : "Binnen und Segeln ohne Motorfragen",
                count: count,
                passMark: nil,
                catalogParts: parts,
                excludesMotorQuestions: true
            )
        }

        let sea = [part(.basis), part(.see), part(.navigation)].compactMap { $0 }
        let inland = [part(.binnen), part(.segeln), withoutMotor].compactMap { $0 }

        if requirement.minutes.count >= 2 {
            let papers = [
                ExamPaper(id: "see", title: "Prüfungsbogen See", minutes: requirement.minutes[0], parts: sea),
                ExamPaper(id: "binnen", title: "Prüfungsbogen Binnen", minutes: requirement.minutes[1], parts: inland),
            ]
            return papers.filter { !$0.parts.isEmpty }
        }
        let all = sea + inland
        guard !all.isEmpty else { return [] }
        let isSea = requirement.sections[.see] != nil
        return [ExamPaper(
            id: isSea ? "see" : "binnen",
            title: isSea ? "Prüfungsbogen See" : "Prüfungsbogen Binnen",
            minutes: requirement.minutes.first ?? 0,
            parts: all
        )]
    }
}

/// A running exam simulation, saved so it can be resumed after leaving the app.
struct SavedExam: Codable, Equatable {
    struct Item: Codable, Equatable {
        let questionID: String
        let partID: String
    }

    let id: UUID
    let paper: ExamPaper
    let licenceTitle: String
    let items: [Item]
    let answerOrders: [String: [Int]]
    let selections: [String: Int]
    let currentIndex: Int
    /// Time used so far in seconds; pauses are not counted.
    let elapsedSeconds: TimeInterval
    let updatedAt: Date

    var answeredCount: Int { selections.count }
    var remainingSeconds: TimeInterval { max(0, TimeInterval(paper.minutes * 60) - elapsedSeconds) }
}

/// The result of one part of a simulated exam.
struct ExamPartResult: Codable, Equatable, Identifiable {
    let title: String
    let correct: Int
    let total: Int
    let passMark: Int?

    var id: String { title }
    var passed: Bool? { passMark.map { correct >= $0 } }
}

/// A finished exam simulation, kept in the history.
struct ExamResult: Codable, Equatable, Identifiable {
    let id: UUID
    let date: Date
    let licenceTitle: String
    let paperTitle: String
    let parts: [ExamPartResult]
    /// Parts of the real exam that the simulation does not contain (e.g. Navigationsaufgabe).
    let notSimulated: [String]
    let secondsUsed: Int
    let timeLimitSeconds: Int

    var correct: Int { parts.reduce(0) { $0 + $1.correct } }
    var total: Int { parts.reduce(0) { $0 + $1.total } }

    /// Failed as soon as one part misses its pass mark; `nil` when a part has no pass mark.
    var passed: Bool? {
        let verdicts = parts.map(\.passed)
        if verdicts.contains(false) { return false }
        if verdicts.contains(where: { $0 == nil }) { return nil }
        return true
    }
}

/// Score history of the exam simulations for the trend chart (oldest attempt first).
struct ExamTrend: Equatable {
    struct Point: Equatable, Identifiable {
        let id: UUID
        /// 1-based, counted in the selection shown.
        let attempt: Int
        let date: Date
        let paperTitle: String
        /// Share of correct answers, 0…100.
        let percent: Double
        let passed: Bool?
    }

    let points: [Point]

    /// - Parameters:
    ///   - results: The stored history, newest first (as in `ProgressManager.examResults`).
    ///   - paperTitle: Only this exam paper; `nil` for all papers.
    ///   - limit: Number of most recent attempts shown.
    init(results: [ExamResult], paperTitle: String? = nil, limit: Int = 20) {
        let selected = results
            .filter { paperTitle == nil || $0.paperTitle == paperTitle }
            .prefix(limit)
            .reversed()
        points = selected.enumerated().map { index, result in
            Point(
                id: result.id,
                attempt: index + 1,
                date: result.date,
                paperTitle: result.paperTitle,
                percent: result.total > 0 ? Double(result.correct) * 100 / Double(result.total) : 0,
                passed: result.passed
            )
        }
    }

    var passedCount: Int { points.filter { $0.passed == true }.count }

    /// Average of the last five attempts in percent.
    var recentAverage: Double? { Self.average(points.suffix(5)) }

    /// Change between the latest attempts and the ones before (up to three each), in percentage points.
    var change: Double? {
        let k = min(3, points.count / 2)
        guard k > 0, let latest = Self.average(points.suffix(k)),
              let before = Self.average(points.dropLast(k).suffix(k)) else { return nil }
        return latest - before
    }

    /// Integer ticks for the x axis, at most `count`.
    func axisTicks(count: Int = 6) -> [Int] {
        guard let last = points.last?.attempt else { return [] }
        let step = max(1, Int((Double(last) / Double(count)).rounded(.up)))
        return Array(stride(from: 1, through: last, by: step))
    }

    /// Paper titles in the history, See before Binnen.
    static func paperTitles(in results: [ExamResult]) -> [String] {
        Array(Set(results.map(\.paperTitle))).sorted { lhs, rhs in
            let order = ["Prüfungsbogen See", "Prüfungsbogen Binnen"]
            return (order.firstIndex(of: lhs) ?? order.count, lhs) < (order.firstIndex(of: rhs) ?? order.count, rhs)
        }
    }

    /// "Prüfungsbogen See" → "See".
    static func shortTitle(_ paperTitle: String) -> String {
        let prefix = "Prüfungsbogen "
        return paperTitle.hasPrefix(prefix) ? String(paperTitle.dropFirst(prefix.count)) : paperTitle
    }

    private static func average<C: Collection>(_ points: C) -> Double? where C.Element == Point {
        guard !points.isEmpty else { return nil }
        return points.reduce(0) { $0 + $1.percent } / Double(points.count)
    }
}
