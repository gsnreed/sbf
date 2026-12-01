import Foundation

/// Everything that is persisted about the user's learning.
struct ProgressSnapshot: Codable, Equatable {
    var version: Int = 1
    /// Keyed by question ID, so progress survives re-ordering or extending the database.
    var progress: [String: QuestionProgress] = [:]
    var bookmarks: Set<String> = []
    var savedSession: SavedSession?
    /// The licence the user wants and the one they already hold (settings).
    var licence: LicenceSelection = .default
    /// Finished exam simulations, newest first.
    var examResults: [ExamResult] = []
    /// An exam simulation that was interrupted and can be resumed.
    var savedExam: SavedExam?

    init(
        progress: [String: QuestionProgress] = [:],
        bookmarks: Set<String> = [],
        savedSession: SavedSession? = nil,
        licence: LicenceSelection = .default,
        examResults: [ExamResult] = [],
        savedExam: SavedExam? = nil
    ) {
        self.progress = progress
        self.bookmarks = bookmarks
        self.savedSession = savedSession
        self.licence = licence
        self.examResults = examResults
        self.savedExam = savedExam
    }

    private enum CodingKeys: String, CodingKey {
        case version, progress, bookmarks, savedSession, licence, examResults, savedExam
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decodeIfPresent(Int.self, forKey: .version) ?? 1
        progress = try container.decodeIfPresent([String: QuestionProgress].self, forKey: .progress) ?? [:]
        bookmarks = try container.decodeIfPresent(Set<String>.self, forKey: .bookmarks) ?? []
        // A saved session that can no longer be decoded is simply dropped.
        savedSession = try? container.decodeIfPresent(SavedSession.self, forKey: .savedSession)
        // Older files have no licence; an unknown value falls back to the default as well.
        licence = (try? container.decodeIfPresent(LicenceSelection.self, forKey: .licence)) ?? .default
        examResults = (try? container.decodeIfPresent([ExamResult].self, forKey: .examResults)) ?? []
        // Like the saved session: an exam that can no longer be decoded is dropped.
        savedExam = try? container.decodeIfPresent(SavedExam.self, forKey: .savedExam)
    }
}

protocol ProgressPersisting: AnyObject {
    func load() -> ProgressSnapshot
    func save(_ snapshot: ProgressSnapshot)
}

/// Stores progress as JSON in Application Support. Works fully offline.
final class FileProgressStore: ProgressPersisting {
    let fileURL: URL

    init(fileURL: URL) {
        self.fileURL = fileURL
    }

    static func makeDefault() -> FileProgressStore {
        let fileManager = FileManager.default
        let base = (try? fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )) ?? fileManager.temporaryDirectory
        let directory = base.appendingPathComponent("BoatLicence", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        return FileProgressStore(fileURL: directory.appendingPathComponent("progress.json"))
    }

    func load() -> ProgressSnapshot {
        guard let data = try? Data(contentsOf: fileURL) else { return ProgressSnapshot() }
        do {
            return try JSONDecoder().decode(ProgressSnapshot.self, from: data)
        } catch {
            // Keep a copy of the unreadable file rather than silently overwriting it.
            let stamp = Int(Date().timeIntervalSince1970)
            let backupURL = fileURL.deletingLastPathComponent()
                .appendingPathComponent("progress-unreadable-\(stamp).json")
            try? FileManager.default.copyItem(at: fileURL, to: backupURL)
            return ProgressSnapshot()
        }
    }

    func save(_ snapshot: ProgressSnapshot) {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            let data = try encoder.encode(snapshot)
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try data.write(to: fileURL, options: .atomic)
        } catch {
            assertionFailure("Saving progress failed: \(error)")
        }
    }
}

/// Non-persistent store for previews and tests.
final class InMemoryProgressStore: ProgressPersisting {
    private(set) var snapshot: ProgressSnapshot
    private(set) var saveCount = 0

    init(snapshot: ProgressSnapshot = ProgressSnapshot()) {
        self.snapshot = snapshot
    }

    func load() -> ProgressSnapshot { snapshot }

    func save(_ snapshot: ProgressSnapshot) {
        self.snapshot = snapshot
        saveCount += 1
    }
}
