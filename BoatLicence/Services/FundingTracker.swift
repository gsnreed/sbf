import Foundation
import Observation

/// Loads the funding status (`funding.json`) and keeps the last known value, so the tracker also
/// shows something offline. The app is otherwise fully offline; this is its only network request.
@Observable
final class FundingTracker {
    private(set) var status: FundingStatus? = nil
    /// When the status was last loaded successfully.
    private(set) var fetchedAt: Date? = nil
    private(set) var isLoading = false
    /// True when the last attempt to load failed (the cached status, if any, stays visible).
    private(set) var lastAttemptFailed = false

    private let url: URL
    private let defaults: UserDefaults
    private let load: (URL) async throws -> Data

    static let statusKey = "fundingStatus"
    static let fetchedKey = "fundingFetchedAt"

    init(
        url: URL = SupportConfig.fundingURL,
        defaults: UserDefaults = .standard,
        load: @escaping (URL) async throws -> Data = FundingTracker.download
    ) {
        self.url = url
        self.defaults = defaults
        self.load = load
        if let data = defaults.data(forKey: Self.statusKey), let cached = try? FundingStatus.decode(data) {
            status = cached
        }
        fetchedAt = defaults.object(forKey: Self.fetchedKey) as? Date
    }

    /// Loads the status unless it was loaded less than `SupportConfig.refreshInterval` ago.
    @MainActor
    func refresh(force: Bool = false, now: Date = Date()) async {
        if !force, let fetchedAt, now.timeIntervalSince(fetchedAt) < SupportConfig.refreshInterval, status != nil { return }
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let data = try await load(url)
            let loaded = try FundingStatus.decode(data)
            status = loaded
            fetchedAt = now
            lastAttemptFailed = false
            defaults.set(data, forKey: Self.statusKey)
            defaults.set(now, forKey: Self.fetchedKey)
        } catch {
            lastAttemptFailed = true
        }
    }

    static func download(_ url: URL) async throws -> Data {
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return data
    }
}
