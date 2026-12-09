import Foundation

/// Un mot à afficher, avec sa position dans le texte (pour l'aperçu « O »).
public struct Word: Equatable {
    public let text: String
    /// Position dans le texte d'origine, en unités UTF-16 (compatible NSString / NSTextView).
    public let range: NSRange
    /// Le mot termine-t-il un paragraphe ?
    public let endsParagraph: Bool

    public init(text: String, range: NSRange, endsParagraph: Bool) {
        self.text = text
        self.range = range
        self.endsParagraph = endsParagraph
    }

    /// Indice (en caractères) de la lettre de fixation, affichée en couleur au centre.
    /// Règle classique de la lecture rapide : un peu avant le milieu du mot, en ignorant
    /// la ponctuation d'ouverture (guillemets, parenthèses).
    public var pivotIndex: Int {
        let chars = Array(text)
        let leading = chars.prefix(while: { !$0.isLetter && !$0.isNumber }).count
        let core = chars.dropFirst(leading).reversed().drop(while: { !$0.isLetter && !$0.isNumber }).count
        let offset: Int
        switch core {
        case 0...1: offset = 0
        case 2...5: offset = 1
        case 6...9: offset = 2
        case 10...13: offset = 3
        default: offset = 4
        }
        return min(leading + offset, max(chars.count - 1, 0))
    }

    /// Le mot découpé en trois : avant la lettre pivot, la lettre pivot, après.
    public var parts: (before: String, pivot: String, after: String) {
        let chars = Array(text)
        guard !chars.isEmpty else { return ("", "", "") }
        let i = pivotIndex
        return (String(chars[..<i]), String(chars[i]), String(chars[(i + 1)...]))
    }
}

public enum Tokenizer {
    /// Découpe le texte en mots, en conservant leur position.
    public static func words(in text: String) -> [Word] {
        let ns = text as NSString
        var result: [Word] = []
        let re = try! NSRegularExpression(pattern: #"\S+"#)
        let matches = re.matches(in: text, range: NSRange(location: 0, length: ns.length))
        for (i, m) in matches.enumerated() {
            let nextStart = i + 1 < matches.count ? matches[i + 1].range.location : ns.length
            let gapRange = NSRange(location: m.range.upperBound, length: nextStart - m.range.upperBound)
            let gap = ns.substring(with: gapRange)
            let paragraphEnd = gap.contains("\n\n") || (i + 1 == matches.count)
            result.append(Word(text: ns.substring(with: m.range), range: m.range, endsParagraph: paragraphEnd))
        }
        return result
    }
}

public enum Pacing {
    public static let minWPM = 100
    public static let maxWPM = 1500
    public static let stepWPM = 25

    /// Durée d'affichage d'un mot : les mots longs, la ponctuation et les fins de
    /// paragraphe restent un peu plus longtemps à l'écran pour garder le sens.
    public static func duration(for word: Word, wpm: Int) -> TimeInterval {
        let base = 60.0 / Double(max(wpm, 1))
        var factor = 1.0
        let length = word.text.count
        if length > 8 { factor += 0.3 }
        if length > 12 { factor += 0.3 }
        if let last = word.text.last {
            if ".!?…".contains(last) { factor += 1.0 }
            else if ",;:—–".contains(last) { factor += 0.5 }
            else if ")»\"”".contains(last), word.text.dropLast().last.map({ ".!?".contains($0) }) == true { factor += 1.0 }
        }
        if word.endsParagraph { factor += 1.0 }
        return base * factor
    }

    /// Temps restant estimé à partir d'un mot donné.
    public static func remaining(from index: Int, in words: [Word], wpm: Int) -> TimeInterval {
        guard index < words.count else { return 0 }
        return words[max(index, 0)...].reduce(0) { $0 + duration(for: $1, wpm: wpm) }
    }

    /// Début de la phrase précédente (pour ⌥←) ou suivante (pour ⌥→).
    public static func sentenceStart(from index: Int, in words: [Word], forward: Bool) -> Int {
        func endsSentence(_ i: Int) -> Bool {
            guard i >= 0, i < words.count, let last = words[i].text.trimmingCharacters(in: CharacterSet(charactersIn: ")»\"”’")).last else { return false }
            return ".!?…".contains(last) || words[i].endsParagraph
        }
        if forward {
            var i = index
            while i < words.count - 1 {
                if endsSentence(i) { return i + 1 }
                i += 1
            }
            return max(words.count - 1, 0)
        } else {
            // Si on est déjà au début d'une phrase, on remonte à la précédente.
            var i = index - 1
            if endsSentence(i) { i -= 1 }
            while i >= 0 {
                if endsSentence(i) { return i + 1 }
                i -= 1
            }
            return 0
        }
    }
}
