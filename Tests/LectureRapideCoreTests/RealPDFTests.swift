#if canImport(PDFKit)
import XCTest
import PDFKit
@testable import LectureRapideCore

/// Test sur un vrai rapport public (CFPB, domaine public), téléchargé par le CI.
/// Ignoré si le fichier n'est pas présent.
final class RealPDFTests: XCTestCase {
    var fixture: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/cfpb.pdf")
    }

    func testCFPBReport() throws {
        guard let doc = PDFDocument(url: fixture) else { throw XCTSkip("PDF de test absent") }
        let extractor = PDFLayoutExtractor()
        let pages = extractor.pages(of: doc)
        let body = extractor.bodyFontSize(of: pages)
        print("Taille du corps détectée : \(body)")
        if let p = pages.first(where: { $0.lines.contains { $0.text.contains("A growing consensus") } }) {
            for line in p.lines {
                print(String(format: "p%d y=%.0f-%.0f size=%.1f | %@", p.index, line.bounds.minY, line.bounds.maxY, line.fontSize, String(line.text.prefix(70))))
            }
        }

        let text = TextCleaner().clean(TextCleaner.normalize(extractor.bodyText(of: pages)))
        if let r = text.range(of: "A growing consensus") {
            print("EXTRAIT : " + String(text[r.lowerBound...].prefix(400)))
        }
        XCTAssertTrue(text.contains("But financial well-being has never been explicitly defined"))
        XCTAssertFalse(text.contains("An important financial literacy mandate"))
        XCTAssertFalse(text.contains("Psychometrics"))

        // Sélection telle qu'Aperçu la copierait (texte brut des pages, notes comprises).
        guard let i = pages.firstIndex(where: { $0.lines.contains { $0.text.contains("A growing consensus") } }),
              let raw1 = doc.page(at: i)?.string, let raw2 = doc.page(at: i + 1)?.string,
              let a = raw1.range(of: "A growing consensus"),
              let b = raw2.range(of: "have yet to be established.") else {
            return XCTFail("passage introuvable")
        }
        let selection = String(raw1[a.lowerBound...]) + "\n" + String(raw2[..<b.upperBound])
        let doc2 = TextCleaner.normalize(extractor.bodyText(of: pages))
        let range = try XCTUnwrap(SelectionLocator.locate(selection: selection, in: doc2))
        let cleaned = TextCleaner().clean(String(doc2[range]))
        print("SÉLECTION : " + cleaned)
        XCTAssertTrue(cleaned.hasPrefix("A growing consensus"))
        XCTAssertTrue(cleaned.hasSuffix("have yet to be established."))
        XCTAssertFalse(cleaned.contains("Dodd-Frank"))
        XCTAssertFalse(cleaned.contains("FINANCIAL EDUCATION"))
    }
}
#endif
