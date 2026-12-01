import XCTest
@testable import BoatLicence

final class SupportTests: XCTestCase {

    private func freshDefaults() -> UserDefaults {
        let name = "SupportTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private let sample = Data(#"{"raised": 412, "goal": 1500, "currency": "EUR", "period": "Jahresziel 2027", "updated": "2026-12-01", "supporters": 57}"#.utf8)

    // MARK: Funding status

    func testFundingStatusDecodes() throws {
        let status = try FundingStatus.decode(sample)
        XCTAssertEqual(status.raised, 412)
        XCTAssertEqual(status.goal, 1500)
        XCTAssertEqual(status.period, "Jahresziel 2027")
        XCTAssertEqual(status.supporters, 57)
        XCTAssertEqual(status.progress, 412.0 / 1500.0, accuracy: 0.0001)
        XCTAssertEqual(status.missing, 1088)
        XCTAssertFalse(status.isGoalReached)
        XCTAssertNotNil(status.updatedDate)
        // The currency format uses a non-breaking space before "€".
        let formatted = status.formatted(1088)
            .replacingOccurrences(of: "\u{00A0}", with: " ")
            .replacingOccurrences(of: "\u{202F}", with: " ")
        XCTAssertEqual(formatted, "1.088 €")
    }

    func testOptionalFieldsCanBeMissing() throws {
        let status = try FundingStatus.decode(Data(#"{"raised": 120, "goal": 99}"#.utf8))
        XCTAssertEqual(status.currency, "EUR")
        XCTAssertNil(status.period)
        XCTAssertNil(status.updatedDate)
        XCTAssertEqual(status.progress, 1, "capped at the goal")
        XCTAssertTrue(status.isGoalReached)
        XCTAssertEqual(status.missing, 0)
    }

    func testInvalidAmountsAreRejected() {
        XCTAssertThrowsError(try FundingStatus.decode(Data(#"{"raised": -5, "goal": 100}"#.utf8)))
        XCTAssertThrowsError(try FundingStatus.decode(Data(#"{"goal": 100}"#.utf8)))
        XCTAssertThrowsError(try FundingStatus.decode(Data("kein json".utf8)))
        XCTAssertEqual(FundingStatus(raised: 10, goal: 0).progress, 0, "no goal, no progress")
    }

    // MARK: Tracker

    func testTrackerLoadsCachesAndRespectsTheInterval() async {
        let defaults = freshDefaults()
        var calls = 0
        let tracker = FundingTracker(defaults: defaults) { _ in
            calls += 1
            return self.sample
        }
        let now = Date(timeIntervalSince1970: 2_000_000_000)

        await tracker.refresh(now: now)
        XCTAssertEqual(tracker.status?.raised, 412)
        XCTAssertEqual(calls, 1)

        await tracker.refresh(now: now.addingTimeInterval(60))
        XCTAssertEqual(calls, 1, "not loaded again within the refresh interval")

        await tracker.refresh(force: true, now: now.addingTimeInterval(120))
        XCTAssertEqual(calls, 2, "pull to refresh loads again")

        await tracker.refresh(now: now.addingTimeInterval(SupportConfig.refreshInterval + 200))
        XCTAssertEqual(calls, 3)

        // A new start of the app shows the cached status before loading.
        let reopened = FundingTracker(defaults: defaults) { _ in throw URLError(.notConnectedToInternet) }
        XCTAssertEqual(reopened.status?.raised, 412)
    }

    func testFailedLoadKeepsTheLastStatus() async {
        let defaults = freshDefaults()
        let online = FundingTracker(defaults: defaults) { _ in self.sample }
        await online.refresh()

        let offline = FundingTracker(defaults: defaults) { _ in throw URLError(.notConnectedToInternet) }
        await offline.refresh(force: true)
        XCTAssertTrue(offline.lastAttemptFailed)
        XCTAssertEqual(offline.status?.raised, 412, "the last known status stays visible")
    }

    func testBrokenFileDoesNotReplaceTheStatus() async {
        let defaults = freshDefaults()
        var payload = sample
        let tracker = FundingTracker(defaults: defaults) { _ in payload }
        await tracker.refresh()
        payload = Data(#"{"raised": "viel"}"#.utf8)
        await tracker.refresh(force: true)
        XCTAssertEqual(tracker.status?.raised, 412)
        XCTAssertTrue(tracker.lastAttemptFailed)
    }

    // MARK: Configuration

    func testConfiguration() {
        XCTAssertEqual(Set(SupportConfig.productIDs).count, SupportConfig.productIDs.count)
        XCTAssertEqual(SupportConfig.fundingURL.scheme, "https")
        XCTAssertTrue(SupportConfig.fundingURL.path.hasSuffix("funding.json"))
        XCTAssertFalse(SupportNote.long.isEmpty)
    }
}
