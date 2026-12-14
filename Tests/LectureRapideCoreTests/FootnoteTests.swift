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
