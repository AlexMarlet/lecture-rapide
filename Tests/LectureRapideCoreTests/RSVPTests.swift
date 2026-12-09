import XCTest
@testable import LectureRapideCore

final class RSVPTests: XCTestCase {
    func testTokenizerKeepsRangesAndParagraphs() {
        let text = "Bonjour le monde.\n\nDeuxième ligne"
        let words = Tokenizer.words(in: text)
        XCTAssertEqual(words.map(\.text), ["Bonjour", "le", "monde.", "Deuxième", "ligne"])
        XCTAssertEqual((text as NSString).substring(with: words[3].range), "Deuxième")
        XCTAssertTrue(words[2].endsParagraph)
        XCTAssertFalse(words[1].endsParagraph)
        XCTAssertTrue(words[4].endsParagraph)
    }

    func testPivotLetter() {
        XCTAssertEqual(Word(text: "a", range: NSRange(), endsParagraph: false).parts.pivot, "a")
        XCTAssertEqual(Word(text: "lire", range: NSRange(), endsParagraph: false).parts.pivot, "i")
        let w = Word(text: "rapidement", range: NSRange(), endsParagraph: false)
        XCTAssertEqual(w.parts.before, "rap")
        XCTAssertEqual(w.parts.pivot, "i")
        XCTAssertEqual(w.parts.after, "dement")
        // La ponctuation d'ouverture est ignorée pour placer le pivot.
        XCTAssertEqual(Word(text: "«lire", range: NSRange(), endsParagraph: false).parts.pivot, "i")
        XCTAssertEqual(Word(text: "—", range: NSRange(), endsParagraph: false).parts.pivot, "—")
    }

    func testPacingSlowsDownOnPunctuation() {
        let plain = Word(text: "mot", range: NSRange(), endsParagraph: false)
        let comma = Word(text: "mot,", range: NSRange(), endsParagraph: false)
        let period = Word(text: "mot.", range: NSRange(), endsParagraph: false)
        XCTAssertEqual(Pacing.duration(for: plain, wpm: 300), 0.2, accuracy: 0.0001)
        XCTAssertGreaterThan(Pacing.duration(for: comma, wpm: 300), Pacing.duration(for: plain, wpm: 300))
        XCTAssertGreaterThan(Pacing.duration(for: period, wpm: 300), Pacing.duration(for: comma, wpm: 300))
    }

    func testSentenceNavigation() {
        let words = Tokenizer.words(in: "Un deux. Trois quatre. Cinq six.")
        XCTAssertEqual(Pacing.sentenceStart(from: 0, in: words, forward: true), 2)
        XCTAssertEqual(Pacing.sentenceStart(from: 3, in: words, forward: true), 4)
        XCTAssertEqual(Pacing.sentenceStart(from: 5, in: words, forward: false), 4)
        XCTAssertEqual(Pacing.sentenceStart(from: 4, in: words, forward: false), 2)
        XCTAssertEqual(Pacing.sentenceStart(from: 1, in: words, forward: false), 0)
    }
}
