import Foundation

/// Where the questions come from.
///
/// The question catalogues are published by the Wasserstraßen- und Schifffahrtsverwaltung des Bundes
/// (WSV) on ELWIS as open data: they may be reused, also commercially, as long as the content stays
/// unchanged and www.elwis.de is named as the source (ELWIS, Haftungsausschluss und Nutzungsbedingungen).
enum CatalogueSource {
    static let name = "www.elwis.de"
    static let edition = "Stand 1. August 2023"

    static let website = URL(string: "https://www.elwis.de")!
    static let licences = URL(string: "https://www.elwis.de/DE/Sportschifffahrt/Sportbootfuehrerscheine/Sportbootfuehrerscheine-node.html")!
    static let binnenCatalogue = URL(string: "https://www.elwis.de/DE/Sportschifffahrt/Sportbootfuehrerscheine/Fragenkatalog-Binnen/Fragenkatalog-Binnen-node.html")!
    static let seeCatalogue = URL(string: "https://www.elwis.de/DE/Sportschifffahrt/Sportbootfuehrerscheine/Fragenkatalog-See/Fragenkatalog-See-node.html")!
    static let termsOfUse = URL(string: "https://www.elwis.de/DE/Service/Haftungsausschluss-und-Nutzungsbedingungen/Haftungsausschluss-und-Nutzungsbedingungen-node")!

    /// The official catalogue a question is taken from. The Basisfragen are identical in both
    /// catalogues and are attributed to the Binnen catalogue, where the app takes them from.
    static func catalogue(for question: Question) -> (title: String, url: URL) {
        question.id.hasPrefix("see-")
            ? ("Fragenkatalog See", seeCatalogue)
            : ("Fragenkatalog Binnen", binnenCatalogue)
    }
}
