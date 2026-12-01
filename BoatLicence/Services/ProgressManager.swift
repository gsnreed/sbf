import Foundation
import Observation

/// Owns the learning progress of every question, bookmarks and the resumable session.
/// Every change is written to the store immediately.
@Observable
final class ProgressManager {
    private(set) var progress: [String: QuestionProgress]
    private(set) var bookmarks: Set<String>
    private(set) var savedSession: SavedSession?
    private(set) var licence: LicenceSelection
    /// Finished exam simulations, newest first.
    private(set) var examResults: [ExamResult]
    /// The interrupted exam simulation, if any.
    private(set) var savedExam: SavedExam?

    static let maxExamResults = 50

    private let store: any ProgressPersisting

    init(store: any ProgressPersisting) {
        self.store = store
        let snapshot = store.load()
        self.progress = snapshot.progress.mapValues { $0.normalized() }
        self.bookmarks = snapshot.bookmarks
        self.savedSession = snapshot.savedSession
        self.licence = snapshot.licence
        self.examResults = snapshot.examResults
        self.savedExam = snapshot.savedExam
    }

    // MARK: Progress

    func progress(for questionID: String) -> QuestionProgress {
        progress[questionID] ?? QuestionProgress()
    }

    func bin(for questionID: String) -> LearningBin {
        progress(for: questionID).bin
    }

    /// Records an answer and returns the bin transition it caused.
    @discardableResult
    func recordAnswer(for questionID: String, correct: Bool, at date: Date = Date()) -> (from: LearningBin, to: LearningBin) {
        var entry = progress(for: questionID)
        let previous = entry.bin
        entry.record(correct: correct, at: date)
        progress[questionID] = entry
        persist()
        return (previous, entry.bin)
    }

    // MARK: Settings

    func setLicence(_ selection: LicenceSelection) {
        guard selection != licence else { return }
        licence = selection
        persist()
    }

    // MARK: Exam simulations

    func addExamResult(_ result: ExamResult) {
        examResults.removeAll { $0.id == result.id }
        examResults.insert(result, at: 0)
        if examResults.count > ProgressManager.maxExamResults {
            examResults.removeLast(examResults.count - ProgressManager.maxExamResults)
        }
        persist()
    }

    func saveExam(_ exam: SavedExam) {
        savedExam = exam
        persist()
    }

    /// Clears the saved exam. If `id` is given, only clears it when it matches.
    func clearSavedExam(id: UUID? = nil) {
        guard let current = savedExam else { return }
        if let id, current.id != id { return }
        savedExam = nil
        persist()
    }

    // MARK: Reset

    /// Clears all learning progress, the resumable session, the interrupted exam and the exam
    /// history. Bookmarks and settings are kept.
    func resetProgress() {
        progress = [:]
        savedSession = nil
        examResults = []
        savedExam = nil
        persist()
    }

    // MARK: Bookmarks

    func isBookmarked(_ questionID: String) -> Bool {
        bookmarks.contains(questionID)
    }

    func toggleBookmark(_ questionID: String) {
        if bookmarks.contains(questionID) {
            bookmarks.remove(questionID)
        } else {
            bookmarks.insert(questionID)
        }
        persist()
    }

    // MARK: Resumable session

    func saveSession(_ session: SavedSession) {
        savedSession = session
        persist()
    }

    /// Clears the saved session. If `id` is given, only clears it when it matches.
    func clearSavedSession(id: UUID? = nil) {
        guard let current = savedSession else { return }
        if let id, current.id != id { return }
        savedSession = nil
        persist()
    }

    // MARK: Persistence

    private func persist() {
        store.save(ProgressSnapshot(
            progress: progress,
            bookmarks: bookmarks,
            savedSession: savedSession,
            licence: licence,
            examResults: examResults,
            savedExam: savedExam
        ))
    }
}
