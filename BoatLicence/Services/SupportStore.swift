import Foundation
import Observation
import StoreKit

/// Voluntary support ("Trinkgeld") through Apple's In-App Purchase.
///
/// The products are consumables without any content: they unlock nothing, they only support the app.
/// Payment, receipts and refunds are handled by Apple; the app only finishes the transactions and
/// counts on this device how often the user has supported it (for the thank-you text).
@Observable
final class SupportStore {
    enum State: Equatable {
        case idle
        case loading
        case purchasing(productID: String)
        case thanks
        case failed(String)
    }

    private(set) var products: [Product] = []
    private(set) var state: State = .idle
    /// How often the user has supported the app on this device.
    private(set) var supportCount: Int

    private let defaults: UserDefaults
    private var updatesTask: Task<Void, Never>? = nil

    static let countKey = "supportCount"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.supportCount = defaults.integer(forKey: Self.countKey)
        // Purchases that complete later (e.g. "Kaufen anfragen" in Family Sharing) arrive here.
        updatesTask = Task.detached { [weak self] in
            for await result in Transaction.updates {
                await self?.handle(result)
            }
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    @MainActor
    func loadProducts() async {
        guard products.isEmpty, state != .loading else { return }
        state = .loading
        do {
            let loaded = try await Product.products(for: SupportConfig.productIDs)
            products = loaded.sorted { $0.price < $1.price }
            state = loaded.isEmpty ? .failed("Die Unterstützung ist gerade nicht verfügbar.") : .idle
        } catch {
            state = .failed("Die Angebote konnten nicht geladen werden. Bitte prüfe die Internetverbindung.")
        }
    }

    @MainActor
    func purchase(_ product: Product) async {
        state = .purchasing(productID: product.id)
        do {
            switch try await product.purchase() {
            case .success(let verification):
                await handle(verification)
            case .userCancelled, .pending:
                state = .idle
            @unknown default:
                state = .idle
            }
        } catch {
            state = .failed("Der Kauf hat nicht geklappt. Bitte versuche es später noch einmal.")
        }
    }

    @MainActor
    func dismissMessage() {
        if case .purchasing = state { return }
        state = .idle
    }

    @MainActor
    private func handle(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = result else {
            state = .failed("Der Kauf konnte nicht bestätigt werden.")
            return
        }
        guard SupportConfig.productIDs.contains(transaction.productID) else { return }
        if transaction.revocationDate == nil {
            supportCount += 1
            defaults.set(supportCount, forKey: Self.countKey)
            state = .thanks
        }
        await transaction.finish()
    }
}
