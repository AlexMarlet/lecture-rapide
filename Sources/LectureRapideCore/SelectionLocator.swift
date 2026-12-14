import Foundation

/// Retrouve, dans le texte « propre » d'un document, le passage que l'utilisateur a sélectionné.
///
/// La sélection copiée contient des éléments parasites (notes, en-têtes…) absents du texte propre,
/// on compare donc uniquement les lettres, en minuscules, et on cherche le début et la fin de la
/// sélection séparément.
public enum SelectionLocator {

    /// Nombre de lettres utilisées pour reconnaître le début ou la fin de la sélection.
    static let keyLength = 40

    public static func locate(selection: String, in document: String) -> Range<String.Index>? {
        let sel = letters(of: TextCleaner.normalize(selection))
        let doc = letters(of: document)
        guard !sel.chars.isEmpty, !doc.chars.isEmpty else { return nil }

        let key = min(keyLength, sel.chars.count)
        let step = 10
        let maxSkip = 600

        // Début : on essaie les premières lettres, puis un peu plus loin si la sélection
        // commence par un élément absent du texte propre (en-tête…), puis on recolle vers l'arrière.
        var start: Int?
        var offset = 0
        while start == nil, offset + key <= sel.chars.count, offset <= maxSkip {
            if let found = find(Array(sel.chars[offset..<(offset + key)]), in: doc.chars, from: 0) {
                var f = found, o = offset
                while o > 0, f > 0, sel.chars[o - 1] == doc.chars[f - 1] { o -= 1; f -= 1 }
                start = f
            } else {
                offset += step
            }
        }
        guard let start else { return nil }

        // Fin : mêmes essais en partant de la fin de la sélection, puis on prolonge vers l'avant.
        var end: Int?
        var endOffset = 0
        while end == nil, sel.chars.count - endOffset - key >= 0, endOffset <= maxSkip {
            let lo = sel.chars.count - endOffset - key
            if let found = find(Array(sel.chars[lo..<(lo + key)]), in: doc.chars, from: start) {
                var e = found + key - 1, s = lo + key - 1
                while s + 1 < sel.chars.count, e + 1 < doc.chars.count, sel.chars[s + 1] == doc.chars[e + 1] { s += 1; e += 1 }
                end = e
            } else {
                endOffset += step
            }
        }
        guard let end, end >= start else { return nil }

        // Étend aux mots entiers.
        var lower = doc.indices[start]
        while lower > document.startIndex {
            let prev = document.index(before: lower)
            if document[prev].isWhitespace { break }
            lower = prev
        }
        var upper = document.index(after: doc.indices[end])
        while upper < document.endIndex, !document[upper].isWhitespace {
            upper = document.index(after: upper)
        }
        return lower..<upper
    }

    /// Lettres du texte (minuscules) et leur position dans le texte d'origine.
    static func letters(of s: String) -> (chars: [Character], indices: [String.Index]) {
        var chars: [Character] = []
        var indices: [String.Index] = []
        var i = s.startIndex
        while i < s.endIndex {
            let c = s[i]
            if c.isLetter, let lower = c.lowercased().first {
                chars.append(lower)
                indices.append(i)
            }
            i = s.index(after: i)
        }
        return (chars, indices)
    }

    static func find(_ needle: [Character], in haystack: [Character], from: Int) -> Int? {
        guard !needle.isEmpty, haystack.count >= needle.count, from <= haystack.count - needle.count else { return nil }
        let first = needle[0]
        var i = from
        let last = haystack.count - needle.count
        while i <= last {
            if haystack[i] == first {
                var j = 1
                while j < needle.count, haystack[i + j] == needle[j] { j += 1 }
                if j == needle.count { return i }
            }
            i += 1
        }
        return nil
    }
}
