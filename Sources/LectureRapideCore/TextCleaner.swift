import Foundation

/// Nettoie un texte copié (en particulier depuis un PDF scientifique) pour ne garder
/// que le fil de la lecture : numéros de page, en-têtes et pieds de page répétés,
/// appels de citation, lignes d'éditeur, bibliographie… sont retirés, et les lignes
/// coupées par la mise en page sont recollées en paragraphes.
public struct TextCleaner {

    public struct Options: Equatable {
        /// Retire numéros de page, en-têtes/pieds de page répétés et lignes d'éditeur.
        public var removePageFurniture = true
        /// Retire les appels de citation : [12], [3–5], (Dupont et al., 2021), (2019)…
        public var removeCitations = true
        /// Retire les appels de note (exposants ¹²³, chiffres collés après un mot).
        public var removeFootnoteMarkers = true
        /// Coupe tout ce qui suit un titre « Références » / « Bibliography ».
        public var dropReferenceSection = true
        /// Retire les URL et DOI au fil du texte.
        public var removeURLs = true
        /// Recolle les lignes en paragraphes et les mots coupés en fin de ligne.
        public var reflowLines = true

        public init() {}

        /// Aucun traitement autre que la normalisation des espaces.
        public static var raw: Options {
            var o = Options()
            o.removePageFurniture = false
            o.removeCitations = false
            o.removeFootnoteMarkers = false
            o.dropReferenceSection = false
            o.removeURLs = false
            o.reflowLines = false
            return o
        }
    }

    /// Ce qui a été retiré, pour l'afficher discrètement à l'utilisateur.
    public struct Report: Equatable {
        public var removedLines = 0
        public var removedCitations = 0
        public var removedFootnoteMarkers = 0
        public var droppedReferenceSection = false

        public init() {}

        public var totalRemoved: Int { removedLines + removedCitations + removedFootnoteMarkers }
    }

    public var options: Options

    public init(options: Options = Options()) {
        self.options = options
    }

    public func clean(_ input: String) -> String {
        cleanWithReport(input).text
    }

    public func cleanWithReport(_ input: String) -> (text: String, report: Report) {
        var rep = Report()

        var lines = Self.normalize(input)
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }

        if options.dropReferenceSection, let cut = Self.referenceHeadingIndex(in: lines) {
            rep.removedLines += lines.count - cut
            lines = Array(lines[..<cut])
            rep.droppedReferenceSection = true
        }

        if options.removePageFurniture {
            let before = lines.count
            lines = Self.removePageFurniture(lines)
            rep.removedLines += before - lines.count
        }

        var text = options.reflowLines ? Self.reflow(lines) : lines.joined(separator: "\n")

        if options.removeURLs {
            text = Self.replace(Self.urlPattern, in: text, with: "")
        }
        if options.removeCitations {
            var n = 0
            for p in Self.citationPatterns {
                n += Self.count(p, in: text)
                text = Self.replace(p, in: text, with: "")
            }
            rep.removedCitations = n
        }
        if options.removeFootnoteMarkers {
            var n = 0
            for p in Self.footnotePatterns {
                n += Self.count(p, in: text)
                text = Self.replace(p, in: text, with: "")
            }
            rep.removedFootnoteMarkers = n
        }

        return (Self.tidySpacing(text), rep)
    }

    // MARK: - Normalisation

    public static func normalize(_ s: String) -> String {
        var t = s.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .replacingOccurrences(of: "\u{2028}", with: "\n")
            .replacingOccurrences(of: "\u{2029}", with: "\n\n")
            .replacingOccurrences(of: "\u{0C}", with: "\n") // saut de page
        let replacements: [(String, String)] = [
            ("\u{FB00}", "ff"), ("\u{FB01}", "fi"), ("\u{FB02}", "fl"),
            ("\u{FB03}", "ffi"), ("\u{FB04}", "ffl"), ("\u{FB05}", "st"), ("\u{FB06}", "st"),
            ("\u{00A0}", " "), ("\u{202F}", " "), ("\u{2009}", " "), ("\u{2007}", " "),
            ("\u{00AD}", ""), ("\u{200B}", ""), ("\u{200C}", ""), ("\u{200D}", ""), ("\u{FEFF}", ""),
            ("\t", " "),
        ]
        for (a, b) in replacements { t = t.replacingOccurrences(of: a, with: b) }
        return t
    }

    // MARK: - Bibliographie

    static let referenceHeading = regex(
        #"^(?:[0-9IVX]+\.?\s*)?(references|reference list|bibliography|bibliographie|références|références bibliographiques|works cited|literature cited|literatur|literaturverzeichnis|bibliografia|referencias)\s*:?$"#,
        options: [.caseInsensitive]
    )

    /// Index de la ligne « Références » si elle apparaît dans la seconde moitié du texte
    /// (pour ne pas couper un texte qui mentionne le mot dans son introduction).
    static func referenceHeadingIndex(in lines: [String]) -> Int? {
        guard lines.count >= 4 else { return nil }
        for (i, line) in lines.enumerated().reversed() where line.count < 40 {
            if matches(referenceHeading, line) {
                return i >= lines.count / 3 ? i : nil
            }
        }
        return nil
    }

    // MARK: - En-têtes, pieds de page, numéros de page

    static let pageNumberLine = regex(
        #"^(?:[-–—|•·]\s*)?(?:(?:page|p\.|pg\.?|seite|pagina)\s*)?\d{1,4}(?:\s*(?:/|of|sur|de|von)\s*\d{1,4})?(?:\s*[-–—|•·])?$"#,
        options: [.caseInsensitive]
    )
    static let romanPageLine = regex(#"^[ivxlcdm]{1,6}$"#, options: [.caseInsensitive])

    /// Lignes typiques de « mobilier » éditorial dans les articles.
    static let furniturePatterns: [NSRegularExpression] = [
        regex(#"^(?:doi\s*:?|https?://(?:dx\.)?doi\.org/)\S+$"#, options: [.caseInsensitive]),
        regex(#"^(?:©|\(c\)|copyright\b).{0,200}$"#, options: [.caseInsensitive]),
        regex(#"^(?:downloaded|accessed|retrieved) (?:from|on|via)\b.{0,200}$"#, options: [.caseInsensitive]),
        regex(#"^(?:received|accepted|published|revised|available online)\b[^.]{0,40}\d{4}.{0,120}$"#, options: [.caseInsensitive]),
        regex(#"^arxiv:\s*\d{4}\.\d{4,5}.{0,80}$"#, options: [.caseInsensitive]),
        regex(#"^(?:preprint|this (?:article|preprint) (?:is|has been)|licensed under|creative commons)\b.{0,200}$"#, options: [.caseInsensitive]),
        regex(#"^vol(?:ume)?\.?\s*\d+.{0,30}(?:no\.?|issue|n°)\s*\d+.{0,60}$"#, options: [.caseInsensitive]),
        regex(#"^[\w.+-]+@[\w-]+\.[\w.-]+$"#),
        regex(#"^\*?\s*(?:corresponding author|e-?mail\s*:).{0,200}$"#, options: [.caseInsensitive]),
    ]

    /// « 4 FINANCIAL WELL-BEING: THE GOAL… » ou « JOURNAL OF X   12 » : numéro de page + titre courant.
    static let numberedRunningHead = regex(
        #"^(?:\d{1,4}\s+[\p{Lu}\d\s:;,.'’&/()\-–—]{6,120}|[\p{Lu}\d\s:;,.'’&/()\-–—]{6,120}\s+\d{1,4})$"#
    )

    static func isPageNumber(_ line: String) -> Bool {
        if matches(pageNumberLine, line) || (line.count <= 6 && matches(romanPageLine, line)) { return true }
        // Le titre en majuscules doit contenir au moins quelques lettres.
        return line.count <= 130
            && line.unicodeScalars.filter({ CharacterSet.uppercaseLetters.contains($0) }).count >= 6
            && matches(numberedRunningHead, line)
    }

    /// Forme « signature » d'une ligne : chiffres remplacés, casse et espaces normalisés.
    /// Permet de reconnaître « Journal of X 12 (2020) 45 » et « … 46 » comme la même ligne.
    static func signature(_ line: String) -> String {
        let lowered = line.lowercased()
        let noDigits = replace(regex(#"\d+"#), in: lowered, with: "#")
        return replace(regex(#"\s+"#), in: noDigits, with: " ")
    }

    static func removePageFurniture(_ lines: [String]) -> [String] {
        // 1. Lignes courtes qui reviennent plusieurs fois (en-têtes / pieds de page courants).
        var counts: [String: Int] = [:]
        for line in lines where isHeaderCandidate(line) {
            counts[signature(line), default: 0] += 1
        }
        let repeated = Set(counts.filter { $0.value >= 2 }.map(\.key))

        var drop = [Bool](repeating: false, count: lines.count)
        for (i, line) in lines.enumerated() where !line.isEmpty {
            if isPageNumber(line)
                || (line.count <= 200 && furniturePatterns.contains(where: { matches($0, line) }))
                || (isHeaderCandidate(line) && repeated.contains(signature(line))) {
                drop[i] = true
            }
        }

        // 2. Titre courant qui n'apparaît qu'une fois, collé à un numéro de page.
        for (a, line) in lines.enumerated() where isPageNumber(line) {
            for direction in [-1, 1] {
                var j = a + direction
                var reach = 0
                while reach < 2, j >= 0, j < lines.count {
                    if !drop[j] {
                        guard looksLikeRunningHead(lines[j]) else { break }
                        drop[j] = true
                    }
                    j += direction
                    reach += 1
                }
            }
        }

        // 3. Notes de bas de page : bloc de lignes « 1 Texte… », « * Texte… » juste avant
        //    un saut de page (numéro de page, pied de page ou en-tête retiré).
        var i = 0
        while i < lines.count {
            guard drop[i], !lines[i].isEmpty else { i += 1; continue }
            let breakStart = i
            while i < lines.count, drop[i] || lines[i].isEmpty { i += 1 }
            if let first = footnoteBlockStart(before: breakStart, lines: lines, drop: drop) {
                for k in first..<breakStart { drop[k] = true }
            }
        }

        return lines.enumerated().filter { !drop[$0.offset] || $0.element.isEmpty }.map(\.element)
    }

    static let footnoteStart = regex(#"^(?:[*†‡§¶]+|[⁰¹²³⁴⁵⁶⁷⁸⁹]+|\d{1,3}(?=\s?\p{L}))\s?\S"#)

    /// Remonte depuis un saut de page pour trouver le début d'un bloc de notes.
    static func footnoteBlockStart(before end: Int, lines: [String], drop: [Bool]) -> Int? {
        var k = end - 1
        var steps = 0
        var start: Int?
        while k >= 0, steps < 30 {
            let line = lines[k]
            if line.isEmpty || drop[k] { k -= 1; continue }
            if matches(footnoteStart, line) {
                start = k
            } else if let s = start {
                if s - k > 10 { break }
            } else if steps >= 8 {
                break
            }
            k -= 1
            steps += 1
        }
        return start
    }

    /// Ligne courte, sans ponctuation finale, qui ne continue pas une phrase : titre courant.
    static func looksLikeRunningHead(_ line: String) -> Bool {
        guard line.count >= 3, line.count <= 60,
              line.rangeOfCharacter(from: .letters) != nil,
              let first = line.first, !first.isLowercase,
              let last = line.last, !".,;:!?-‐".contains(last)
        else { return false }
        return line.split(separator: " ").count <= 8
    }

    /// Une ligne peut être un en-tête courant si elle est courte et ne ressemble pas
    /// à une phrase qui continue (pas de ponctuation finale de phrase en cours).
    static func isHeaderCandidate(_ line: String) -> Bool {
        let n = line.count
        guard n >= 3, n <= 120 else { return false }
        // Au moins une lettre : sinon c'est un numéro de page, déjà traité ailleurs.
        return line.rangeOfCharacter(from: .letters) != nil
    }

    // MARK: - Recollage des lignes

    static func reflow(_ lines: [String]) -> String {
        let nonEmpty = lines.filter { !$0.isEmpty }
        let lengths = nonEmpty.map(\.count).sorted()
        let typical = lengths.isEmpty ? 0 : lengths[(lengths.count * 3) / 4] // 75e percentile
        var paragraphs: [String] = []
        var current = ""

        func flush() {
            let p = current.trimmingCharacters(in: .whitespaces)
            if !p.isEmpty { paragraphs.append(p) }
            current = ""
        }

        var previous: String? = nil
        for line in lines {
            if line.isEmpty {
                flush()
                previous = nil
                continue
            }
            if let prev = previous {
                if endsParagraph(prev, next: line, typicalLength: typical) {
                    flush()
                    current = line
                } else if let joined = joinHyphenated(current, line) {
                    current = joined
                } else {
                    current += " " + line
                }
            } else {
                current = current.isEmpty ? line : current + " " + line
            }
            previous = line
        }
        flush()
        return paragraphs.joined(separator: "\n\n")
    }

    /// Une ligne nettement plus courte que les autres, qui finit une phrase, suivie
    /// d'une ligne qui commence par une majuscule : c'est une fin de paragraphe.
    static func endsParagraph(_ prev: String, next: String, typicalLength: Int) -> Bool {
        guard let last = prev.last, ".!?:»\"”".contains(last) else { return false }
        // Une très longue ligne n'est pas une ligne de mise en page mais un paragraphe entier
        // (texte copié depuis une page web, Word, un mail…).
        if prev.count > 160 { return true }
        guard let first = next.first, first.isUppercase || first.isNumber || "•–—-".contains(first) else { return false }
        guard typicalLength >= 30 else { return false }
        return Double(prev.count) < Double(typicalLength) * 0.75
    }

    /// « recher-» + « che » → « recherche ».
    static func joinHyphenated(_ current: String, _ next: String) -> String? {
        guard current.hasSuffix("-") || current.hasSuffix("‐"),
              current.count >= 2,
              let beforeHyphen = current.dropLast().last, beforeHyphen.isLetter,
              let first = next.first, first.isLowercase
        else { return nil }
        return String(current.dropLast()) + next
    }

    // MARK: - Citations, notes, URL

    static let urlPattern = regex(#"\s*(?:https?://|www\.)\S+|\s*\bdoi:\s*\S+"#, options: [.caseInsensitive])

    static let citationPatterns: [NSRegularExpression] = {
        // Un élément « Auteur(s), 2021a » ou « Auteur 2021, p. 12 ».
        let item = #"(?:(?:see|e\.g\.|cf\.|voir|i\.e\.)[,\s]+)?\p{Lu}[\p{L}'’-]+[^()\[\];]{0,100}?,?\s+(?:19|20)\d{2}[a-z]?(?:\s*,\s*(?:19|20)\d{2}[a-z]?)*(?:\s*,\s*(?:p|pp)\.\s*[\d–-]+)?"#
        return [
            // [12] [3, 7] [4–9] [1,2,5-8]
            regex(#"\s*\[\s*\d{1,4}(?:\s*[-–,;]\s*\d{1,4})*\s*\]"#),
            // (Dupont et al., 2021; Martin 2019a)
            regex(#"\s*\(\s*"# + item + #"(?:\s*;\s*"# + item + #")*\s*\)"#),
            // Smith et al. (2020) → Smith et al.
            regex(#"\s*\(\s*(?:19|20)\d{2}[a-z]?(?:\s*[,;]\s*(?:19|20)\d{2}[a-z]?)*\s*\)"#),
        ]
    }()

    static let footnotePatterns: [NSRegularExpression] = [
        // Exposants Unicode : résultats¹² , étude³
        regex(#"[⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁽⁾]+(?:[,‚][⁰¹²³⁴⁵⁶⁷⁸⁹]+)*"#),
        // Chiffres collés après une ponctuation de fin : « … observed.12 The » / « results,3 and »
        regex(#"(?<=\p{Ll}[.,;:])\d{1,3}(?:[,–-]\d{1,3})*(?=\s|$)"#),
        // Chiffres collés à un mot en minuscules : « studies12 show » (pas CO2, H2O)
        regex(#"(?<=\p{Ll}{3})\d{1,2}(?:[,–-]\d{1,2})*(?=[\s.,;:)]|$)"#),
    ]

    static func tidySpacing(_ s: String) -> String {
        var t = s
        t = replace(regex(#"[ ]{2,}"#), in: t, with: " ")
        t = replace(regex(#" +([.,;:!?)\]»])"#), in: t, with: "$1")
        t = replace(regex(#"([(\[«]) +"#), in: t, with: "$1")
        t = replace(regex(#"\(\s*\)|\[\s*\]"#), in: t, with: "")
        t = replace(regex(#" *\n *"#), in: t, with: "\n")
        t = replace(regex(#"\n{3,}"#), in: t, with: "\n\n")
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Outils regex

    static func regex(_ pattern: String, options: NSRegularExpression.Options = []) -> NSRegularExpression {
        // Les motifs sont des constantes : une erreur ici est un bug de développement.
        try! NSRegularExpression(pattern: pattern, options: options)
    }

    static func matches(_ re: NSRegularExpression, _ s: String) -> Bool {
        re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil
    }

    static func count(_ re: NSRegularExpression, in s: String) -> Int {
        re.numberOfMatches(in: s, range: NSRange(s.startIndex..., in: s))
    }

    static func replace(_ re: NSRegularExpression, in s: String, with template: String) -> String {
        re.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: template)
    }
}
