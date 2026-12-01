import StoreKit
import SwiftUI

/// Why the app needs support, how much has come in so far, and one-time support via the App Store.
struct SupportView: View {
    @Environment(SupportStore.self) private var support
    @Environment(FundingTracker.self) private var funding

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                header
                FundingCard(status: funding.status, isLoading: funding.isLoading, failed: funding.lastAttemptFailed) {
                    Task { await funding.refresh(force: true) }
                }
                supportOptions
                footnote
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Unterstützen")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await funding.refresh(force: true) }
        .task {
            await funding.refresh()
            await support.loadProducts()
        }
    }

    // MARK: Header with the note

    private var header: some View {
        VStack(spacing: 12) {
            Image(systemName: "heart.fill")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 68, height: 68)
                .background(Theme.accentGradient, in: Circle())
                .padding(.top, 8)
            Text("Diese App gibt es nur mit deiner Hilfe")
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.primaryText)
                .multilineTextAlignment(.center)
            Text(SupportNote.long)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Support options

    @ViewBuilder
    private var supportOptions: some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Einmalig unterstützen", systemImage: "hand.thumbsup.fill")

            if support.state == .thanks || support.supportCount > 0 {
                ThanksBanner(count: support.supportCount)
            }

            if support.products.isEmpty {
                if case .failed(let message) = support.state {
                    VStack(spacing: 10) {
                        Text(message)
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondaryText)
                            .multilineTextAlignment(.center)
                        Button("Erneut versuchen") {
                            support.dismissMessage()
                            Task { await support.loadProducts() }
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                    .frame(maxWidth: .infinity)
                    .nauticalCard()
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 80)
                }
            } else {
                ForEach(support.products, id: \.id) { product in
                    SupportProductButton(
                        product: product,
                        isPurchasing: support.state == .purchasing(productID: product.id),
                        isDisabled: isPurchasing
                    ) {
                        Task { await support.purchase(product) }
                    }
                }
                if case .failed(let message) = support.state {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(Theme.wrong)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var isPurchasing: Bool {
        if case .purchasing = support.state { return true }
        return false
    }

    private var footnote: some View {
        Text("Freiwillige Unterstützung ohne Gegenleistung: Es werden keine Funktionen freigeschaltet, alle Inhalte bleiben kostenlos. Bezahlt wird über Apple; es handelt sich nicht um eine steuerlich absetzbare Spende. Der Stand oben wird aus dem Internet geladen (GitHub) und zeigt die Beträge nach Abzug der App-Store-Gebühren.")
            .font(.footnote)
            .foregroundStyle(Theme.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The note about why support is needed, used on the home screen and the support page.
enum SupportNote {
    static let short = "Kostenlos und werbefrei – weitergehen kann es nur, wenn genug Menschen die App unterstützen."
    static let long = "Diese App ist kostenlos und ohne Werbung. Sie kann nur weitergeführt werden, wenn genug Menschen sie unterstützen: Allein die Mitgliedschaft im Apple-Entwicklerprogramm kostet 99 € im Jahr – ohne sie verschwindet die App aus dem App Store. Dazu kommen Aktualisierungen, wenn sich die Fragenkataloge ändern."
}

// MARK: - Tracker

/// Amount raised against the goal, with a progress bar.
struct FundingCard: View {
    let status: FundingStatus?
    let isLoading: Bool
    let failed: Bool
    let retry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let status {
                HStack(alignment: .firstTextBaseline) {
                    Text(status.formatted(status.raised))
                        .font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Theme.primaryText)
                    Text("von \(status.formatted(status.goal))")
                        .font(.headline)
                        .foregroundStyle(Theme.secondaryText)
                    Spacer()
                    Text("\(Int((status.progress * 100).rounded())) %")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(status.isGoalReached ? Theme.correct : Theme.accent)
                }
                CapsuleProgressBar(value: status.progress, tint: status.isGoalReached ? Theme.correct : Theme.turquoise)
                    .frame(height: 12)
                Text(detail(status))
                    .font(.subheadline)
                    .foregroundStyle(status.isGoalReached ? Theme.correct : Theme.primaryText)
                if let date = status.updatedDate {
                    Text("Stand: \(date.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "de_DE"))))")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
            } else if isLoading {
                ProgressView("Stand wird geladen …")
                    .frame(maxWidth: .infinity, minHeight: 80)
            } else {
                Text("Der aktuelle Stand konnte nicht geladen werden.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                Button("Erneut versuchen", action: retry)
                    .font(.subheadline.weight(.semibold))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .nauticalCard()
        .accessibilityElement(children: .combine)
    }

    private func detail(_ status: FundingStatus) -> String {
        var parts: [String] = []
        if let period = status.period { parts.append(period) }
        if status.isGoalReached {
            parts.append("Ziel erreicht – danke!")
        } else {
            parts.append("es fehlen noch \(status.formatted(status.missing))")
        }
        if let supporters = status.supporters, supporters > 0 {
            parts.append("\(supporters) \(supporters == 1 ? "Unterstützer:in" : "Unterstützer:innen")")
        }
        return parts.joined(separator: " · ")
    }
}

// MARK: - Buttons and banner

private struct SupportProductButton: View {
    let product: Product
    let isPurchasing: Bool
    let isDisabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "heart.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(product.displayName)
                        .font(.headline)
                        .foregroundStyle(Theme.primaryText)
                    if !product.description.isEmpty {
                        Text(product.description)
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                Spacer()
                if isPurchasing {
                    ProgressView()
                } else {
                    Text(product.displayPrice)
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Theme.accentGradient, in: Capsule())
                }
            }
            .nauticalCard(padding: 14)
        }
        .buttonStyle(PressableCardStyle())
        .disabled(isDisabled)
        .accessibilityLabel("\(product.displayName), \(product.displayPrice)")
    }
}

private struct ThanksBanner: View {
    let count: Int

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .font(.title2)
                .foregroundStyle(Theme.correct)
            Text(count > 1 ? "Danke! Du hast die App schon \(count)-mal unterstützt." : "Danke für deine Unterstützung!")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.primaryText)
            Spacer(minLength: 0)
        }
        .nauticalCard(padding: 14)
        .transition(.opacity)
    }
}

// MARK: - Home card

/// Card on the home screen: the note and the tracker in short, opens the support page.
struct SupportCard: View {
    @Environment(FundingTracker.self) private var funding

    var body: some View {
        NavigationLink(value: HomeRoute.support) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    Image(systemName: "heart.fill")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Theme.accentGradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("App unterstützen")
                            .font(.headline)
                            .foregroundStyle(Theme.primaryText)
                        Text(SupportNote.short)
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondaryText)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.secondaryText)
                }
                if let status = funding.status {
                    VStack(alignment: .leading, spacing: 6) {
                        CapsuleProgressBar(value: status.progress, tint: status.isGoalReached ? Theme.correct : Theme.turquoise)
                        Text("\(status.formatted(status.raised)) von \(status.formatted(status.goal))\(status.period.map { " · \($0)" } ?? "")")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
            }
            .nauticalCard(padding: 14)
        }
        .buttonStyle(PressableCardStyle())
        .task { await funding.refresh() }
    }
}

#Preview {
    NavigationStack {
        SupportView()
    }
    .environment(SupportStore())
    .environment(FundingTracker(load: { _ in
        Data(#"{"raised": 412, "goal": 1500, "currency": "EUR", "period": "Jahresziel 2027", "updated": "2026-12-01", "supporters": 57}"#.utf8)
    }))
}
