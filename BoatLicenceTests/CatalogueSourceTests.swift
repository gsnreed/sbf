import XCTest
@testable import BoatLicence

final class CatalogueSourceTests: XCTestCase {
    func testLinksPointToElwis() {
        let urls = [CatalogueSource.website, CatalogueSource.licences, CatalogueSource.binnenCatalogue,
                    CatalogueSource.seeCatalogue, CatalogueSource.termsOfUse]
        for url in urls {
            XCTAssertEqual(url.scheme, "https", url.absoluteString)
            XCTAssertEqual(url.host, "www.elwis.de", url.absoluteString)
        }
        XCTAssertEqual(CatalogueSource.name, "www.elwis.de")
    }

    func testQuestionsAreAttributedToTheirCatalogue() {
        let basis = Question(id: "sbf-022", number: 22, topic: "Basisfragen", question: "?", answers: ["a", "b"], correctAnswer: 0)
        let segeln = Question(id: "sbf-280", number: 280, topic: "Spezifische Fragen Segeln", question: "?", answers: ["a", "b"], correctAnswer: 0)
        let see = Question(id: "see-104", number: 104, topic: "Spezifische Fragen See", question: "?", answers: ["a", "b"], correctAnswer: 0)
        XCTAssertEqual(CatalogueSource.catalogue(for: basis).url, CatalogueSource.binnenCatalogue)
        XCTAssertEqual(CatalogueSource.catalogue(for: segeln).title, "Fragenkatalog Binnen")
        XCTAssertEqual(CatalogueSource.catalogue(for: see).url, CatalogueSource.seeCatalogue)
        XCTAssertEqual(CatalogueSource.catalogue(for: see).title, "Fragenkatalog See")
    }
}
