#if canImport(PDFKit)
import XCTest
import PDFKit
import CoreText
@testable import LectureRapideCore

/// Génère un vrai PDF (en-têtes, corps, exposant, notes, numéros de page) et vérifie l'extraction.
final class PDFLayoutTests: XCTestCase {

    struct Run { let text: String; let size: CGFloat; let x: CGFloat; let y: CGFloat }

    func makePDF(_ pages: [[Run]]) -> PDFDocument {
        let data = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: 612, height: 792)
        let consumer = CGDataConsumer(data: data as CFMutableData)!
        let ctx = CGContext(consumer: consumer, mediaBox: &box, nil)!
        for runs in pages {
            ctx.beginPDFPage(nil)
            for run in runs {
                let font = NSFont(name: "Helvetica", size: run.size)!
                let line = CTLineCreateWithAttributedString(NSAttributedString(string: run.text, attributes: [.font: font]))
                ctx.textPosition = CGPoint(x: run.x, y: run.y)
                CTLineDraw(line, ctx)
            }
            ctx.endPDFPage()
        }
        ctx.closePDF()
        return PDFDocument(data: data as Data)!
    }

    func width(_ text: String, size: CGFloat) -> CGFloat {
        let font = NSFont(name: "Helvetica", size: size)!
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]))
        return CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
    }

    func page(number: Int, header: String) -> [Run] {
        var runs = [Run(text: header, size: 8, x: 72, y: 750)]
        for i in 1...12 {
            let text = "Body line \(i) of page \(number) contains enough ordinary words to be read"
            let y = CGFloat(690 - i * 14)
            runs.append(Run(text: text, size: 10, x: 72, y: y))
            if number == 1 && i == 3 {
                // Appel de note en exposant collé à la fin de la ligne.
                runs.append(Run(text: "1", size: 6, x: 72 + width(text, size: 10), y: y + 4))
            }
        }
        if number == 1 {
            runs.append(Run(text: "1 This footnote must never be read during speed reading.", size: 8, x: 72, y: 110))
            runs.append(Run(text: "It even continues on a second footnote line.", size: 8, x: 72, y: 100))
        }
        runs.append(Run(text: "\(number)", size: 9, x: 300, y: 40))
        return runs
    }

    func testKeepsBodyAndDropsHeadersFootnotesAndPageNumbers() {
        let doc = makePDF([page(number: 1, header: "Journal of Testing 4 (2024) 1-10"),
                           page(number: 2, header: "Smith and Jones")])
        let text = PDFLayoutExtractor().bodyText(of: doc)

        XCTAssertTrue(text.contains("Body line 1 of page 1"), text)
        XCTAssertTrue(text.contains("Body line 12 of page 2"), text)
        XCTAssertFalse(text.contains("footnote"), text)
        XCTAssertFalse(text.contains("Journal of Testing"), text)
        XCTAssertFalse(text.contains("Smith and Jones"), text)
        let lines = text.components(separatedBy: "\n")
        XCTAssertFalse(lines.contains("1"), text)
        XCTAssertFalse(lines.contains("2"), text)
        XCTAssertFalse(text.contains("read1"), text)
    }
}
#endif
