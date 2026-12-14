#if canImport(PDFKit)
import Foundation
import PDFKit

/// Extrait le texte d'un PDF en tenant compte de la mise en page, pour ne garder que le
/// corps du texte : les en-têtes et pieds de page (repérés par leur position en haut ou en bas
/// de la page), les notes de bas de page (police plus petite, sous le dernier paragraphe) et les
/// appels de note en exposant (petits chiffres collés aux mots) sont écartés.
public struct PDFLayoutExtractor {

    /// Une ligne de texte telle qu'elle apparaît sur la page.
    public struct Line: Equatable {
        public var text: String
        /// Rectangle de la ligne, en points, dans le repère de la page (origine en bas à gauche).
        public var bounds: CGRect
        /// Taille de police dominante de la ligne.
        public var fontSize: CGFloat
        public var pageIndex: Int
    }

    public struct Page {
        public var index: Int
        public var box: CGRect
        public var lines: [Line]
    }

    /// Part de la hauteur de page considérée comme zone d'en-tête / de pied de page.
    public var marginBand: CGFloat = 0.09

    public init() {}

    // MARK: - API

    /// Texte du corps de tout le document, une ligne par ligne du PDF.
    public func bodyText(of document: PDFDocument) -> String {
        bodyText(of: pages(of: document))
    }

    public func bodyText(of pages: [Page]) -> String {
        let body = bodyFontSize(of: pages)
        let repeated = repeatedMarginSignatures(in: pages)
        var out: [String] = []
        for page in pages {
            for line in keptLines(of: page, bodySize: body, repeated: repeated) {
                out.append(line.text)
            }
        }
        return out.joined(separator: "\n")
    }

    // MARK: - Lecture du PDF

    public func pages(of document: PDFDocument) -> [Page] {
        (0..<document.pageCount).compactMap { i in
            guard let page = document.page(at: i) else { return nil }
            return Page(index: i, box: page.bounds(for: .cropBox), lines: lines(of: page, index: i))
        }
    }

    func lines(of page: PDFPage, index: Int) -> [Line] {
        let box = page.bounds(for: .cropBox)
        guard let selection = page.selection(for: box) else { return [] }
        var result: [Line] = []
        for lineSelection in selection.selectionsByLine() {
            let bounds = lineSelection.bounds(for: page)
            guard let (text, size) = Self.textAndSize(of: lineSelection, fallbackHeight: bounds.height) else { continue }
            result.append(Line(text: text, bounds: bounds, fontSize: size, pageIndex: index))
        }
        return result
    }

    /// Texte de la ligne sans les appels de note en exposant, et sa taille de police dominante.
    static func textAndSize(of selection: PDFSelection, fallbackHeight: CGFloat) -> (String, CGFloat)? {
        guard let attributed = selection.attributedString, attributed.length > 0 else {
            let s = selection.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return s.isEmpty ? nil : (s, fallbackHeight * 0.8)
        }
        let full = NSRange(location: 0, length: attributed.length)
        let ns = attributed.string as NSString

        // Taille dominante : celle qui couvre le plus de lettres.
        var weights: [CGFloat: Int] = [:]
        attributed.enumerateAttribute(.font, in: full) { value, range, _ in
            guard let font = value as? NSFont else { return }
            let letters = ns.substring(with: range).unicodeScalars.filter { CharacterSet.letters.contains($0) }.count
            weights[Self.round(font.pointSize), default: 0] += max(letters, 1)
        }
        guard let dominant = weights.max(by: { $0.value < $1.value })?.key else {
            let s = attributed.string.trimmingCharacters(in: .whitespacesAndNewlines)
            return s.isEmpty ? nil : (s, fallbackHeight * 0.8)
        }

        // Retire les petits chiffres / symboles en exposant (appels de note) collés au texte.
        var text = ""
        attributed.enumerateAttribute(.font, in: full) { value, range, _ in
            let piece = ns.substring(with: range)
            if let font = value as? NSFont,
               font.pointSize < dominant * 0.8,
               Self.isNoteMarker(piece) {
                return
            }
            text += piece
        }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : (trimmed, dominant)
    }

    static func isNoteMarker(_ s: String) -> Bool {
        let t = s.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty, t.count <= 8 else { return false }
        return t.unicodeScalars.allSatisfy { CharacterSet(charactersIn: "0123456789,–-*†‡§¶ab").contains($0) }
    }

    static func round(_ size: CGFloat) -> CGFloat { (size * 2).rounded() / 2 }

    // MARK: - Analyse

    /// Taille de police du corps du texte : la plus fréquente dans le document.
    public func bodyFontSize(of pages: [Page]) -> CGFloat {
        var weights: [CGFloat: Int] = [:]
        for page in pages {
            for line in page.lines { weights[Self.round(line.fontSize), default: 0] += line.text.count }
        }
        return weights.max(by: { $0.value < $1.value })?.key ?? 10
    }

    /// Lignes de marge (haut/bas) qui reviennent sur plusieurs pages : en-têtes courants.
    func repeatedMarginSignatures(in pages: [Page]) -> Set<String> {
        var pagesBySignature: [String: Set<Int>] = [:]
        for page in pages {
            for line in page.lines where zone(of: line, in: page.box) != .body {
                pagesBySignature[TextCleaner.signature(line.text), default: []].insert(page.index)
            }
        }
        return Set(pagesBySignature.filter { $0.value.count >= 2 }.map(\.key))
    }

    enum Zone { case top, body, bottom }

    func zone(of line: Line, in box: CGRect) -> Zone {
        let band = box.height * marginBand
        if line.bounds.minY >= box.maxY - band { return .top }
        if line.bounds.maxY <= box.minY + band { return .bottom }
        return .body
    }

    func keptLines(of page: Page, bodySize: CGFloat, repeated: Set<String>) -> [Line] {
        let isBodySize: (Line) -> Bool = { abs($0.fontSize - bodySize) < 0.75 }
        let isSmall: (Line) -> Bool = { $0.fontSize < bodySize - 0.75 }

        // Bas du dernier paragraphe de la page (lignes à la taille du corps, hors marges).
        let bodyLines = page.lines.filter { isBodySize($0) && zone(of: $0, in: page.box) == .body }
        let lowestBody = bodyLines.map(\.bounds.minY).min()
        let lineHeight = bodySize * 1.2

        return page.lines.filter { line in
            let z = zone(of: line, in: page.box)

            // 1. En-têtes et pieds de page.
            if z != .body {
                if TextCleaner.isPageNumber(line.text) { return false }
                if repeated.contains(TextCleaner.signature(line.text)) { return false }
                if !isBodySize(line) { return false }
                if isIsolated(line, in: page, lineHeight: lineHeight) { return false }
            }

            // 2. Notes de bas de page : petite police, sous le dernier paragraphe du corps.
            if isSmall(line), let lowestBody, line.bounds.maxY <= lowestBody + lineHeight * 0.3 {
                return false
            }
            return true
        }
    }

    /// Une ligne séparée de ses voisines par un grand espace (typique d'un en-tête ou d'un pied).
    func isIsolated(_ line: Line, in page: Page, lineHeight: CGFloat) -> Bool {
        let others = page.lines.filter { $0 != line }
        let nearest = others.map { other -> CGFloat in
            if other.bounds.minY >= line.bounds.maxY { return other.bounds.minY - line.bounds.maxY }
            if other.bounds.maxY <= line.bounds.minY { return line.bounds.minY - other.bounds.maxY }
            return 0
        }.min() ?? .greatestFiniteMagnitude
        return nearest > lineHeight * 1.2
    }
}
#endif
