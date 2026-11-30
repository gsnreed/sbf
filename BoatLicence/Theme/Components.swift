import SwiftUI

// MARK: - Card

struct NauticalCard: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .strokeBorder(Theme.cardBorder, lineWidth: 1)
            )
            .shadow(color: Theme.shadow, radius: 10, x: 0, y: 4)
    }
}

extension View {
    func nauticalCard(padding: CGFloat = 16) -> some View {
        modifier(NauticalCard(padding: padding))
    }
}

// MARK: - Button styles

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Theme.accentGradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.accent)
            .padding(.vertical, 15)
            .padding(.horizontal, 18)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Theme.cardBorder, lineWidth: 1)
            )
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Subtle press feedback for tappable cards.
struct PressableCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Progress

struct ProgressRing: View {
    var progress: Double
    var lineWidth: CGFloat = 10
    var tint: Color = Theme.turquoise
    var track: Color = Color.white.opacity(0.18)

    var body: some View {
        ZStack {
            Circle().stroke(track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .animation(.easeOut(duration: 0.6), value: progress)
    }
}

struct CapsuleProgressBar: View {
    var value: Double
    var tint: Color = Theme.accent
    var track: Color = Theme.cardBorder
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(tint)
                    .frame(width: proxy.size.width * min(max(value, 0), 1))
            }
        }
        .frame(height: height)
        .animation(.easeOut(duration: 0.4), value: value)
    }
}

/// A single horizontal bar split into the five bins.
struct BinDistributionBar: View {
    let statistics: LearningStatistics
    var height: CGFloat = 10
    var emptyColor: Color = Theme.cardBorder

    var body: some View {
        GeometryReader { proxy in
            let visibleBins = LearningBin.allCases.filter { statistics.count(in: $0) > 0 }
            let spacing: CGFloat = 2
            let available = max(proxy.size.width - spacing * CGFloat(max(visibleBins.count - 1, 0)), 0)
            HStack(spacing: spacing) {
                if visibleBins.isEmpty {
                    Capsule().fill(emptyColor)
                } else {
                    ForEach(visibleBins) { bin in
                        Rectangle()
                            .fill(bin.color)
                            .frame(width: available * statistics.fraction(in: bin))
                    }
                }
            }
            .clipShape(Capsule())
        }
        .frame(height: height)
        .animation(.easeOut(duration: 0.4), value: statistics)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            LearningBin.allCases
                .map { "\($0.title): \(statistics.count(in: $0))" }
                .joined(separator: ", ")
        )
    }
}

// MARK: - Small pieces

struct Chip: View {
    let text: String
    var systemImage: String?
    var tint: Color = Theme.accent

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
            }
            Text(text).lineLimit(1)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(tint.opacity(0.12), in: Capsule())
    }
}

struct BinBadge: View {
    let bin: LearningBin

    var body: some View {
        Chip(text: bin == .mastered ? "Mastered" : bin.title, systemImage: bin.systemImage, tint: bin.color)
            .accessibilityLabel("Learning status: \(bin.title)")
    }
}

struct SectionHeader: View {
    let title: String
    var systemImage: String?

    var body: some View {
        HStack(spacing: 8) {
            if let systemImage {
                Image(systemName: systemImage).foregroundStyle(Theme.accent)
            }
            Text(title)
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.primaryText)
            Spacer()
        }
        .accessibilityAddTraits(.isHeader)
    }
}

/// A list row for a question: number, text, bin and bookmark state.
struct QuestionRow: View {
    let question: Question
    let bin: LearningBin
    let isBookmarked: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(question.number)")
                .font(.subheadline.weight(.bold).monospacedDigit())
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .foregroundStyle(bin.color)
                .frame(width: 40, height: 40)
                .background(bin.color.opacity(0.14), in: Circle())

            VStack(alignment: .leading, spacing: 5) {
                Text(question.question)
                    .font(.subheadline)
                    .foregroundStyle(Theme.primaryText)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                HStack(spacing: 6) {
                    Image(systemName: bin.systemImage).foregroundStyle(bin.color)
                    Text(bin.title)
                    if question.image != nil {
                        Image(systemName: "photo")
                    }
                }
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
            }

            Spacer(minLength: 0)

            if isBookmarked {
                Image(systemName: "bookmark.fill")
                    .foregroundStyle(Theme.sandAccent)
                    .accessibilityLabel("Bookmarked")
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

/// A friendly empty state used in sheets and lists.
struct EmptyStateView: View {
    let title: String
    let message: String
    let systemImage: String

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(Theme.accentGradient)
            Text(title)
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.primaryText)
                .multilineTextAlignment(.center)
            Text(message)
                .font(.body)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(24)
    }
}
