import Foundation

// The theoretical exam of the Sportbootführerschein (SBF) depends on which licence you want and
// which one you already have. `ExamTable` encodes the official overview row by row.
// Abbreviations: AM = unter Antriebsmaschine (motor), S = unter Segel (sail), AMS = both.

/// The licence the user wants to obtain.
enum TargetLicence: String, Codable, CaseIterable, Identifiable {
    case seeBinnenAMS, seeBinnenAM, seeBinnenS, see, binnenAMS, binnenAM, binnenS

    var id: String { rawValue }

    var title: String {
        switch self {
        case .seeBinnenAMS: return "See + Binnen AMS"
        case .seeBinnenAM: return "See + Binnen AM"
        case .seeBinnenS: return "See + Binnen S"
        case .see: return "See"
        case .binnenAMS: return "Binnen AMS"
        case .binnenAM: return "Binnen AM"
        case .binnenS: return "Binnen S"
        }
    }

    var explanation: String {
        switch self {
        case .seeBinnenAMS: return "See und Binnen, unter Antriebsmaschine und Segel"
        case .seeBinnenAM: return "See und Binnen unter Antriebsmaschine"
        case .seeBinnenS: return "See und Binnen unter Segel"
        case .see: return "Seeschifffahrtsstraßen"
        case .binnenAMS: return "Binnen unter Antriebsmaschine und Segel"
        case .binnenAM: return "Binnen unter Antriebsmaschine"
        case .binnenS: return "Binnen unter Segel"
        }
    }
}

/// The licence(s) the user already holds.
enum OwnedLicence: String, Codable, CaseIterable, Identifiable {
    case none
    case binnenS
    case binnenSBefore2012
    case binnenSAfter2012
    case binnenAM
    case binnenAMS
    case see
    case seeSKS
    case seeBinnenSBefore2012
    case seeBinnenSAfter2012
    case seeBinnenAM
    case seeBinnenAMSKS

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: return "Keinen SBF"
        case .binnenS: return "Binnen S"
        case .binnenSBefore2012: return "Binnen S (vor 01.05.2012)"
        case .binnenSAfter2012: return "Binnen S (nach 30.04.2012)"
        case .binnenAM: return "Binnen AM"
        case .binnenAMS: return "Binnen AMS"
        case .see: return "See"
        case .seeSKS: return "See + SKS"
        case .seeBinnenSBefore2012: return "See + Binnen S (vor 01.05.2012)"
        case .seeBinnenSAfter2012: return "See + Binnen S (nach 30.04.2012)"
        case .seeBinnenAM: return "See + Binnen AM"
        case .seeBinnenAMSKS: return "See + Binnen AM + SKS"
        }
    }
}

/// The user's choice in the settings. Persisted with the learning progress.
struct LicenceSelection: Codable, Equatable {
    var target: TargetLicence
    var owned: OwnedLicence

    /// Without a choice the whole catalogue (Basis, See, Binnen, Segeln) is relevant.
    static let `default` = LicenceSelection(target: .seeBinnenAMS, owned: .none)
}

/// A column of the exam overview.
enum ExamSection: String, CaseIterable, Identifiable {
    case basis, see, navigation, binnen, segeln

    var id: String { rawValue }

    var title: String {
        switch self {
        case .basis: return "Basisfragen"
        case .see: return "Spezifische Fragen See"
        case .navigation: return "Navigationsaufgaben"
        case .binnen: return "Spezifische Fragen Binnen"
        case .segeln: return "Spezifische Fragen Segeln"
        }
    }

    /// The part of the bundled catalogue this section is taken from; `nil` = not in the app.
    var catalogPart: CatalogPart? {
        switch self {
        case .basis: return .basis
        case .binnen: return .binnen
        case .segeln: return .segeln
        case .see: return .see
        case .navigation: return nil
        }
    }
}

/// The parts of the bundled catalogues (SBF Binnen and SBF See), recognised by their topic names.
/// The Basisfragen are identical in both catalogues and exist only once.
enum CatalogPart: String, CaseIterable, Codable {
    case basis, binnen, segeln, see

    static func part(forTopic topic: String) -> CatalogPart? {
        let name = topic.lowercased()
        if name.contains("basis") { return .basis }
        if name.contains("segeln") { return .segeln }
        if name.contains("binnen") { return .binnen }
        if name.contains("fragen see") || name == "see" { return .see }
        return nil
    }
}

/// What the theoretical exam consists of for one combination.
struct ExamRequirement: Equatable {
    /// Number of questions per section; sections that are missing are not part of the exam ("–").
    let sections: [ExamSection: Int]
    /// One block across spez. Binnen and Segeln without engine questions ("21 ohne Motorfragen").
    let withoutMotor: Int?
    /// The block "ohne Motorfragen" also contains the basic questions ("inkl. Basisteil").
    let withoutMotorIncludesBasis: Bool
    /// Segeln needs no exam but a conversion ("keine Prüfung erforderlich, Umschreibung").
    let sailingByConversion: Bool
    /// Exam time in minutes; two values for two exam parts ("60 + 35").
    let minutes: [Int]

    var totalQuestions: Int { sections.values.reduce(0, +) + (withoutMotor ?? 0) }

    var timeText: String { minutes.map(String.init).joined(separator: " + ") + " Min." }

    /// Catalogue parts whose questions are needed for this exam.
    var catalogParts: Set<CatalogPart> {
        var parts = Set(sections.keys.compactMap(\.catalogPart))
        if withoutMotor != nil {
            parts.formUnion([.binnen, .segeln])
            if withoutMotorIncludesBasis { parts.insert(.basis) }
        }
        return parts
    }

    /// Exam sections the app cannot cover because their questions are not in the catalogue.
    var missingSections: [ExamSection] {
        ExamSection.allCases.filter { sections[$0] != nil && $0.catalogPart == nil }
    }

    /// Whether questions marked as engine questions are left out for this catalogue part.
    func excludesMotorQuestions(in part: CatalogPart) -> Bool {
        guard withoutMotor != nil else { return false }
        switch part {
        case .binnen, .segeln: return true
        case .basis: return withoutMotorIncludesBasis
        case .see: return false
        }
    }
}

enum ExamOutcome: Equatable {
    case exam(ExamRequirement)
    /// No exam needed; the licence is converted ("Umschreibung bei der DSV-Zentrale").
    case conversionOnly
}

enum ExamTable {
    struct Row {
        let target: TargetLicence
        let owned: OwnedLicence
        let outcome: ExamOutcome
        /// The total printed in the overview, kept to check the row.
        let listedTotal: Int?
    }

    static func outcome(for selection: LicenceSelection) -> ExamOutcome {
        let row = rows.first { $0.target == selection.target && $0.owned == selection.owned }
            ?? rows.first { $0.target == selection.target }
        return row?.outcome ?? .conversionOnly
    }

    /// The "already owned" options the overview lists for a target, in the overview's order.
    static func ownedOptions(for target: TargetLicence) -> [OwnedLicence] {
        rows.filter { $0.target == target }.map(\.owned)
    }

    private static func exam(
        _ sections: [ExamSection: Int],
        withoutMotor: Int? = nil,
        includesBasis: Bool = false,
        sailingByConversion: Bool = false,
        minutes: [Int]
    ) -> ExamOutcome {
        .exam(ExamRequirement(
            sections: sections,
            withoutMotor: withoutMotor,
            withoutMotorIncludesBasis: includesBasis,
            sailingByConversion: sailingByConversion,
            minutes: minutes
        ))
    }

    /// The overview "Sportbootführerschein – Theoretischer Teil", row by row.
    static let rows: [Row] = [
        // See + Binnen AMS
        Row(target: .seeBinnenAMS, owned: .none,
            outcome: exam([.basis: 7, .see: 23, .navigation: 9, .binnen: 23, .segeln: 7], minutes: [60, 45]), listedTotal: 69),
        // See + Binnen AM
        Row(target: .seeBinnenAM, owned: .none,
            outcome: exam([.basis: 7, .see: 23, .navigation: 9, .binnen: 23], minutes: [60, 35]), listedTotal: 62),
        Row(target: .seeBinnenAM, owned: .binnenSBefore2012,
            outcome: exam([.basis: 7, .see: 23, .navigation: 9], minutes: [60]), listedTotal: 39),
        Row(target: .seeBinnenAM, owned: .binnenSAfter2012,
            outcome: exam([.basis: 7, .see: 23, .navigation: 9, .binnen: 23], minutes: [60, 35]), listedTotal: 62),
        // See + Binnen S
        Row(target: .seeBinnenS, owned: .none,
            outcome: exam([.basis: 7, .see: 23, .navigation: 9], withoutMotor: 21, minutes: [60, 35]), listedTotal: 60),
        Row(target: .seeBinnenS, owned: .binnenAM,
            outcome: exam([.see: 23, .navigation: 9, .segeln: 7], minutes: [50, 15]), listedTotal: 39),
        // See
        Row(target: .see, owned: .none,
            outcome: exam([.basis: 7, .see: 23, .navigation: 9], minutes: [60]), listedTotal: 39),
        Row(target: .see, owned: .binnenAMS,
            outcome: exam([.see: 23, .navigation: 9], minutes: [50]), listedTotal: 32),
        Row(target: .see, owned: .binnenAM,
            outcome: exam([.see: 23, .navigation: 9], minutes: [50]), listedTotal: 32),
        Row(target: .see, owned: .binnenS,
            outcome: exam([.basis: 7, .see: 23, .navigation: 9], minutes: [60]), listedTotal: 39),
        // Binnen AMS
        Row(target: .binnenAMS, owned: .none,
            outcome: exam([.basis: 7, .binnen: 23, .segeln: 7], minutes: [60]), listedTotal: 37),
        Row(target: .binnenAMS, owned: .seeSKS,
            outcome: exam([.binnen: 23], sailingByConversion: true, minutes: [35]), listedTotal: 23),
        Row(target: .binnenAMS, owned: .see,
            outcome: exam([.binnen: 23, .segeln: 7], minutes: [45]), listedTotal: 30),
        // Binnen AM
        Row(target: .binnenAM, owned: .none,
            outcome: exam([.basis: 7, .binnen: 23], minutes: [45]), listedTotal: 30),
        Row(target: .binnenAM, owned: .seeBinnenSBefore2012, outcome: .conversionOnly, listedTotal: nil),
        Row(target: .binnenAM, owned: .seeBinnenSAfter2012,
            outcome: exam([.binnen: 23], minutes: [35]), listedTotal: 23),
        Row(target: .binnenAM, owned: .see,
            outcome: exam([.binnen: 23], minutes: [35]), listedTotal: 23),
        Row(target: .binnenAM, owned: .binnenSBefore2012,
            outcome: exam([.basis: 7], minutes: [15]), listedTotal: 7),
        Row(target: .binnenAM, owned: .binnenSAfter2012,
            outcome: exam([.basis: 7, .binnen: 23], minutes: [45]), listedTotal: 30),
        // Binnen S
        Row(target: .binnenS, owned: .none,
            outcome: exam([:], withoutMotor: 25, includesBasis: true, minutes: [35]), listedTotal: 25),
        Row(target: .binnenS, owned: .seeBinnenAMSKS, outcome: .conversionOnly, listedTotal: nil),
        Row(target: .binnenS, owned: .seeBinnenAM,
            outcome: exam([.segeln: 7], minutes: [15]), listedTotal: 7),
        Row(target: .binnenS, owned: .seeSKS,
            outcome: exam([:], withoutMotor: 21, minutes: [35]), listedTotal: 21),
        Row(target: .binnenS, owned: .see,
            outcome: exam([:], withoutMotor: 21, minutes: [35]), listedTotal: 21),
        Row(target: .binnenS, owned: .binnenAM,
            outcome: exam([.segeln: 7], minutes: [15]), listedTotal: 7),
    ]
}
