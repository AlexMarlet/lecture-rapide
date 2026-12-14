import XCTest
@testable import LectureRapideCore

/// Notes de bas de page et titres courants quand on n'a que le texte (sans le PDF).
final class FootnoteTextTests: XCTestCase {
    let cleaner = TextCleaner()

    func testFootnotesBeforePageBreakAreDropped() {
        let input = """
        The first line of the body is long enough to look like a normal line here
        and the sentence continues on this second line of the body text, so that
        1 This is a footnote that should never be read by the speed reader.
        2 Another footnote with some details that
        continue on a second line of the note.
        12
        Running Title of the Paper
        it finishes properly after the page break with a few more words.
        """
        let out = cleaner.clean(input)
        XCTAssertFalse(out.contains("footnote"), out)
        XCTAssertFalse(out.contains("second line of the note"), out)
        XCTAssertFalse(out.contains("Running Title"), out)
        XCTAssertTrue(out.contains("so that it finishes properly after the page break"), out)
    }

    func testBodyWithoutFootnotesIsKeptAroundPageNumber() {
        let input = """
        The first line of the body is long enough to look like a normal line here
        and the sentence continues on this second line of the body text, so that
        13
        it finishes properly after the page break with a few more words.
        """
        XCTAssertTrue(cleaner.clean(input).contains("second line of the body text, so that it finishes"))
    }
}

final class SelectionLocatorTests: XCTestCase {
    let segA = "Speed reading presents words one at a time at a fixed point on the screen, "
    let segB = "so that the eyes never have to travel along the line or jump back to the start of the next one."

    func testFindsSelectionDespiteFootnoteInTheMiddle() {
        let doc = "Introduction. " + segA + segB + " Then the article goes on."
        let selection = segA + "\n1 A footnote that is not in the clean text.\n" + segB
        let range = SelectionLocator.locate(selection: selection, in: doc)
        XCTAssertNotNil(range)
        XCTAssertEqual(range.map { String(doc[$0]) }, segA + segB)
    }

    func testFindsSelectionStartingWithARunningHeader() {
        let doc = "Introduction. " + segA + segB + " Then the article goes on."
        let selection = "Journal of Reading 4 (2024)\n" + segA + segB
        let range = SelectionLocator.locate(selection: selection, in: doc)
        XCTAssertEqual(range.map { String(doc[$0]) }, segA + segB)
    }

    func testReturnsNilWhenTextIsElsewhere() {
        XCTAssertNil(SelectionLocator.locate(selection: segA + segB, in: "Something completely different, nothing in common at all here."))
    }
}

/// Cas réel signalé : rapport du CFPB copié depuis Aperçu, à cheval sur deux pages.
final class RealWorldTextTests: XCTestCase {
    func testCFPBPageBreakWithFootnotesAndNumberedFooter() {
        let input = """
        A growing consensus is emerging that the ultimate measure of success for financial literacy
        efforts should be improvement in individual financial well-being. But financial well-being has
        ¹ An important financial literacy mandate is set forth in Section 1013(d) of the Dodd-Frank Act, which directs the
        Bureau, through its Office of Financial Education, to develop and implement initiatives intended to “educate and
        empower consumers to make better informed financial decisions” and to “develop and implement a strategy to
        improve the financial literacy of consumers.” (12 U.S.C. § 5493(d)(1)&(2)). The Dodd-Frank Act also mandated the
        creation of other offices within the Bureau that are responsible for, among other things, developing financial
        education and policy initiatives to support the financial well-being of particular segments of the consumer population
        (12 U.S.C. § 5493(b),(e),(g)).
        ² The research team responsible for conducting the research and analysis described in this report includes Bureau
        staff as well as a team of research contractors led by the Corporation for Enterprise Development (CFED), including
        the University of Wisconsin-Madison Center for Financial Security, the Urban Institute, ICF International, and Vector
        Psychometrics.
        4 FINANCIAL WELL-BEING: THE GOAL OF FINANCIAL EDUCATION
        never been explicitly defined, nor is there a standard way to measure it. Overall, the literature
        paints a picture of nuanced, complex interactions between financial knowledge, understanding,
        and actions taken. However, rigorously identified links between these factors and financial
        outcomes have yet to be established.
        """
        let out = TextCleaner().clean(input)
        XCTAssertTrue(out.contains("But financial well-being has never been explicitly defined"), out)
        XCTAssertFalse(out.contains("Dodd-Frank"), out)
        XCTAssertFalse(out.contains("Psychometrics"), out)
        XCTAssertFalse(out.contains("FINANCIAL EDUCATION"), out)
    }
}
