import Foundation

/// Settings for supporting the app ("Trinkgeld-Kasse") and for the funding tracker.
enum SupportConfig {
    /// Consumable in-app purchases, cheapest first. They must exist with exactly these IDs in
    /// App Store Connect (and in `StoreKit/Support.storekit` for testing in Xcode).
    static let productIDs = ["sbf.support.small", "sbf.support.medium", "sbf.support.large"]

    /// Where the app reads the funding status: `funding.json` in the repository root (main branch).
    static let fundingURL = URL(string: "https://raw.githubusercontent.com/gsnreed/sbf/main/funding.json")!

    /// The status is loaded at most this often, unless the user pulls to refresh.
    static let refreshInterval: TimeInterval = 6 * 60 * 60
}

/// How much support has come in so far and the goal, as published in `funding.json`.
struct FundingStatus: Codable, Equatable {
    /// Amount received so far, after App Store fees.
    let raised: Double
    /// Amount needed for the current period.
    let goal: Double
    /// ISO currency code, e.g. "EUR".
    let currency: String
    /// What the goal is for, e.g. "Jahresziel 2027".
    let period: String?
    /// Day of the last update, "yyyy-MM-dd".
    let updated: String?
    /// Number of supporters, if published.
    let supporters: Int?

    init(raised: Double, goal: Double, currency: String = "EUR", period: String? = nil, updated: String? = nil, supporters: Int? = nil) {
        self.raised = raised
        self.goal = goal
        self.currency = currency
        self.period = period
        self.updated = updated
        self.supporters = supporters
    }

    enum DecodingFailure: Error {
        case invalidAmount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        raised = try container.decode(Double.self, forKey: .raised)
        goal = try container.decode(Double.self, forKey: .goal)
        currency = (try? container.decodeIfPresent(String.self, forKey: .currency)) ?? "EUR"
        period = try? container.decodeIfPresent(String.self, forKey: .period)
        updated = try? container.decodeIfPresent(String.self, forKey: .updated)
        supporters = try? container.decodeIfPresent(Int.self, forKey: .supporters)
        guard raised.isFinite, goal.isFinite, raised >= 0, goal >= 0 else { throw DecodingFailure.invalidAmount }
    }

    static func decode(_ data: Data) throws -> FundingStatus {
        try JSONDecoder().decode(FundingStatus.self, from: data)
    }

    /// Share of the goal reached, 0…1.
    var progress: Double { goal > 0 ? min(1, raised / goal) : 0 }
    var missing: Double { max(0, goal - raised) }
    var isGoalReached: Bool { goal > 0 && raised >= goal }

    var updatedDate: Date? {
        guard let updated else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        return formatter.date(from: updated)
    }

    func formatted(_ amount: Double) -> String {
        amount.formatted(.currency(code: currency).precision(.fractionLength(0)).locale(Locale(identifier: "de_DE")))
    }
}
