import XCTest
@testable import LectureRapideCore

final class TextCleanerTests: XCTestCase {
    let cleaner = TextCleaner()

    /// Extrait typique copié depuis un PDF d'article, à cheval sur deux pages.
    let pdfSample = """
    Journal of Cognitive Science 12 (2021) 101–118
    The effect of rapid serial visual presentation on comprehension has been stud-
    ied extensively in the last decades [3, 7]. Early work (Rayner et al., 2016;
    Potter 1984) suggested that reading speed could be increased without loss.
    However, Smith and Jones (2019) showed that regressions matter.12 These results
    were later replicated in larger samples.
    104
    Journal of Cognitive Science 12 (2021) 101–118
    Downloaded from https://academic.example.com on 3 March 2022
    In this paper we propose a new method based on adaptive pacing, which takes
    into account word length and punctuation.
    105
    """

    func testRemovesPageNumbersAndRunningHeaders() {
        let out = cleaner.clean(pdfSample)
        XCTAssertFalse(out.contains("Journal of Cognitive Science"), out)
        XCTAssertFalse(out.contains("104"), out)
        XCTAssertFalse(out.contains("105"), out)
        XCTAssertFalse(out.contains("Downloaded from"), out)
    }

    func testRejoinsHyphenatedWordsAndLines() {
        let out = cleaner.clean(pdfSample)
        XCTAssertTrue(out.contains("has been studied extensively"), out)
        XCTAssertTrue(out.contains("which takes into account"), out)
    }

    func testRemovesCitations() {
        let out = cleaner.clean(pdfSample)
        XCTAssertFalse(out.contains("[3, 7]"), out)
        XCTAssertFalse(out.contains("Rayner"), out)
        XCTAssertFalse(out.contains("(2019)"), out)
        XCTAssertTrue(out.contains("in the last decades."), out)
        XCTAssertTrue(out.contains("Early work suggested"), out)
        XCTAssertTrue(out.contains("Smith and Jones showed"), out)
    }

    func testRemovesFootnoteMarkers() {
        let out = cleaner.clean(pdfSample)
        XCTAssertTrue(out.contains("regressions matter. These results"), out)
        XCTAssertEqual(cleaner.clean("Des résultats¹² importants."), "Des résultats importants.")
        XCTAssertEqual(cleaner.clean("as shown by previous studies12 in rats."), "as shown by previous studies in rats.")
    }

    func testKeepsChemicalFormulasAndNumbers() {
        let input = "The CO2 level rose by 12 percent in 2020 across 3 sites."
        XCTAssertEqual(cleaner.clean(input), input)
    }

    func testKeepsParenthesesThatAreNotCitations() {
        let input = "We tested participants (N = 2000) in two groups (young and old)."
        XCTAssertEqual(cleaner.clean(input), input)
    }

    func testDropsReferenceSection() {
        let input = """
        Introduction text that is long enough to be a real paragraph of the article.
        More body text here with several words to read quickly.
        Final conclusion of the paper.
        References
        [1] Rayner, K. (2016). So much to read, so little time.
        [2] Potter, M. C. (1984). Rapid serial visual presentation.
        """
        let result = cleaner.cleanWithReport(input)
        XCTAssertTrue(result.report.droppedReferenceSection)
        XCTAssertTrue(result.text.contains("Final conclusion of the paper."))
        XCTAssertFalse(result.text.contains("So much to read"))
    }

    func testReferencesWordEarlyInTextIsKept() {
        let input = """
        References
        This essay starts with a heading that only looks like a bibliography.
        It goes on for a while.
        And continues further.
        """
        XCTAssertTrue(cleaner.clean(input).contains("This essay starts"))
    }

    func testKeepsParagraphBreaks() {
        let input = "Premier paragraphe court.\n\nSecond paragraphe."
        XCTAssertEqual(cleaner.clean(input), "Premier paragraphe court.\n\nSecond paragraphe.")
    }

    func testLongLinesAreParagraphs() {
        let a = String(repeating: "mot ", count: 50) + "fin."
        let b = "Nouveau paragraphe ici."
        XCTAssertEqual(cleaner.clean(a + "\n" + b), a + "\n\n" + b)
    }

    func testLigaturesAndNonBreakingSpaces() {
        XCTAssertEqual(cleaner.clean("une e\u{FB03}cacité\u{00A0}certaine"), "une efficacité certaine")
    }

    func testRawOptionsKeepEverything() {
        let raw = TextCleaner(options: .raw).clean("Voir [3] page 12")
        XCTAssertEqual(raw, "Voir [3] page 12")
    }

    func testPlainProseIsUntouched() {
        let input = "Il était une fois, dans un pays lointain, une liseuse qui lisait très vite."
        XCTAssertEqual(cleaner.clean(input), input)
    }
}
