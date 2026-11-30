import XCTest
@testable import BoatLicence

final class ProgressPersistenceTests: XCTestCase {
    private var fileURL: URL!

    override func setUp() {
        super.setUp()
        fileURL = TestData.temporaryFileURL()
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent())
        super.tearDown()
    }

    func testProgressSurvivesRelaunch() {
        let first = ProgressManager(store: FileProgressStore(fileURL: fileURL))
        first.recordAnswer(for: "q1", correct: true)
        first.recordAnswer(for: "q1", correct: true)
        first.recordAnswer(for: "q2", correct: false)
        first.toggleBookmark("q3")

        // Simulates closing and reopening the app.
        let second = ProgressManager(store: FileProgressStore(fileURL: fileURL))
        XCTAssertEqual(second.bin(for: "q1"), .correct2)
        XCTAssertEqual(second.progress(for: "q1").totalAttempts, 2)
        XCTAssertEqual(second.progress(for: "q1").consecutiveCorrect, 2)
        XCTAssertNotNil(second.progress(for: "q1").lastAttempt)
        XCTAssertEqual(second.bin(for: "q2"), .wrong)
        XCTAssertEqual(second.progress(for: "q2").totalIncorrect, 1)
        XCTAssertEqual(second.bin(for: "unknown"), .notAnswered)
        XCTAssertTrue(second.isBookmarked("q3"))
    }

    func testMasteredStaysMasteredAcrossRelaunch() {
        let first = ProgressManager(store: FileProgressStore(fileURL: fileURL))
        for _ in 0..<3 { first.recordAnswer(for: "q1", correct: true) }
        let second = ProgressManager(store: FileProgressStore(fileURL: fileURL))
        XCTAssertEqual(second.bin(for: "q1"), .mastered)
    }

    func testResetClearsProgressButKeepsBookmarks() {
        let manager = ProgressManager(store: FileProgressStore(fileURL: fileURL))
        manager.recordAnswer(for: "q1", correct: true)
        manager.toggleBookmark("q1")
        manager.resetProgress()

        XCTAssertEqual(manager.bin(for: "q1"), .notAnswered)
        XCTAssertNil(manager.savedSession)
        XCTAssertTrue(manager.isBookmarked("q1"))

        let reloaded = ProgressManager(store: FileProgressStore(fileURL: fileURL))
        XCTAssertEqual(reloaded.bin(for: "q1"), .notAnswered)
        XCTAssertTrue(reloaded.isBookmarked("q1"))
    }

    func testMissingFileStartsFresh() {
        let manager = ProgressManager(store: FileProgressStore(fileURL: fileURL))
        XCTAssertTrue(manager.progress.isEmpty)
        XCTAssertTrue(manager.bookmarks.isEmpty)
    }

    func testCorruptFileStartsFreshAndKeepsBackup() throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: fileURL)

        let manager = ProgressManager(store: FileProgressStore(fileURL: fileURL))
        XCTAssertTrue(manager.progress.isEmpty)

        let files = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        XCTAssertTrue(files.contains { $0.hasPrefix("progress-unreadable-") }, "files: \(files)")
    }

    func testOlderSnapshotWithMissingKeysDecodes() throws {
        let json = #"{ "progress": { "q1": { "consecutiveCorrect": 1, "totalAttempts": 1, "totalCorrect": 1, "totalIncorrect": 0, "bin": 2 } } }"#
        let snapshot = try JSONDecoder().decode(ProgressSnapshot.self, from: Data(json.utf8))
        XCTAssertEqual(snapshot.progress["q1"]?.bin, .correct1)
        XCTAssertTrue(snapshot.bookmarks.isEmpty)
        XCTAssertNil(snapshot.savedSession)
    }
}
