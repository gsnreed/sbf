import SwiftUI
import UIKit

/// The maritime colour palette and shared styling constants.
/// Every adaptive colour has a light and a dark variant.
enum Theme {
    // Brand colours
    static let deepNavy = Color(hex: 0x061A33)
    static let navy = Color(hex: 0x0B2545)
    static let ocean = Color(hex: 0x13679E)
    static let turquoise = Color(hex: 0x1FA9A4)
    static let sand = Color(hex: 0xE9DCC3)

    // Adaptive colours
    static let background = Color(light: 0xF4F1EA, dark: 0x061423)
    static let card = Color(light: 0xFFFFFF, dark: 0x0F2740)
    static let cardBorder = Color(light: 0xE6DFD0, dark: 0x1C3A58)
    static let primaryText = Color(light: 0x0B2545, dark: 0xEAF2F8)
    static let secondaryText = Color(light: 0x5A6B7D, dark: 0x9FB3C6)
    static let accent = Color(light: 0x13679E, dark: 0x3FC1C9)
    static let sandAccent = Color(light: 0xB8925A, dark: 0xE2C792)
    static let correct = Color(light: 0x23905F, dark: 0x3CC98A)
    static let wrong = Color(light: 0xC93C3C, dark: 0xF06B6B)
    static let shadow = Color.black.opacity(0.07)

    static let headerGradient = LinearGradient(
        colors: [deepNavy, navy, ocean],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let accentGradient = LinearGradient(
        colors: [ocean, turquoise],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let cornerRadius: CGFloat = 18

    /// An SF Symbol for a topic name, chosen by keyword with a generic fallback.
    static func icon(forTopic topic: String) -> String {
        let name = topic.lowercased()
        let mapping: [(keywords: [String], symbol: String)] = [
            // The three sections of the official SBF-Binnen catalogue.
            (["segeln"], "sailboat.fill"),
            (["binnen"], "ferry.fill"),
            (["basisfragen"], "book.closed.fill"),
            (["schall", "sound"], "speaker.wave.2.fill"),
            (["licht", "light"], "lightbulb.fill"),
            (["betonnung", "tonne", "seezeichen", "zeichen", "buoy", "mark", "beacon"], "flag.fill"),
            (["ausweich", "vorfahrt", "fahrregel", "kollision", "right of way", "collision", "rules"], "arrow.triangle.swap"),
            (["navigation", "seekarte", "karte", "gezeiten", "chart"], "safari.fill"),
            (["sicherheit", "notfall", "seenot", "rettung", "safety", "emergency"], "lifepreserver.fill"),
            (["wetter", "wind", "weather"], "cloud.sun.rain.fill"),
            (["seemannschaft", "knoten", "manöver", "seamanship", "knot", "boat"], "sailboat.fill"),
            (["motor", "antrieb", "technik", "engine"], "gearshape.fill"),
            (["recht", "gesetz", "vorschrift", "verordnung", "law", "regulation"], "book.closed.fill"),
        ]
        for entry in mapping where entry.keywords.contains(where: { name.contains($0) }) {
            return entry.symbol
        }
        return "water.waves"
    }
}

extension LearningBin {
    var color: Color {
        switch self {
        case .notAnswered: return Color(light: 0x7F95AB, dark: 0x8DA4BC)
        case .wrong: return Theme.wrong
        case .correct1: return Color(light: 0xD08A2E, dark: 0xEBAE5C)
        case .correct2: return Color(light: 0x2A7FBA, dark: 0x5AA8E0)
        case .mastered: return Color(light: 0x16958F, dark: 0x3FC1C9)
        }
    }

    var systemImage: String {
        switch self {
        case .notAnswered: return "circle.dashed"
        case .wrong: return "xmark.circle.fill"
        case .correct1: return "1.circle.fill"
        case .correct2: return "2.circle.fill"
        case .mastered: return "checkmark.seal.fill"
        }
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// A colour that switches between a light and a dark mode variant.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension Double {
    /// Formats 0…1 as a whole percentage, e.g. `0.734` → `"73 %"`.
    var percentText: String {
        "\(Int((self * 100).rounded())) %"
    }
}
