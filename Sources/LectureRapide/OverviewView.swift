import AppKit
import SwiftUI
import LectureRapideCore

/// Aperçu (touche O) : le texte entier, avec le mot en cours surligné.
/// Un clic sur un mot reprend la lecture à cet endroit.
struct OverviewView: NSViewRepresentable {
    let text: String
    let words: [Word]
    let currentRange: NSRange?
    let dark: Bool
    let highlight: NSColor
    let onSelectWord: (Int) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = OverviewScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.autohidesScrollers = true

        let textView = ClickableTextView(frame: NSRect(x: 0, y: 0, width: 600, height: 400))
        textView.isEditable = false
        textView.isSelectable = false
        textView.drawsBackground = false
        textView.textContainerInset = NSSize(width: 48, height: 32)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
                textView.textContainer?.widthTracksTextView = true
        textView.minSize = NSSize(width: 0, height: 0)
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        scroll.documentView = textView
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let textView = scroll.documentView as? ClickableTextView,
              let storage = textView.textStorage else { return }
        let c = context.coordinator

        textView.onClick = { location in
            if let i = Self.wordIndex(at: location, in: words) { onSelectWord(i) }
        }

        let foreground: NSColor = dark ? NSColor(white: 0.85, alpha: 1) : NSColor(white: 0.15, alpha: 1)
        if c.text != text || c.dark != dark {
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = 6
            paragraph.paragraphSpacing = 12
            storage.setAttributedString(NSAttributedString(string: text, attributes: [
                .font: NSFont.systemFont(ofSize: 17),
                .foregroundColor: foreground,
                .paragraphStyle: paragraph,
            ]))
            c.text = text
            c.dark = dark
            c.highlighted = nil
        }

        if c.highlighted != currentRange {
            if let old = c.highlighted, NSMaxRange(old) <= storage.length {
                storage.removeAttribute(.backgroundColor, range: old)
                storage.addAttribute(.foregroundColor, value: foreground, range: old)
            }
            if let r = currentRange, NSMaxRange(r) <= storage.length {
                storage.addAttribute(.backgroundColor, value: highlight.withAlphaComponent(0.85), range: r)
                storage.addAttribute(.foregroundColor, value: NSColor.white, range: r)
                textView.scrollRangeToVisible(r)
            }
            c.highlighted = currentRange
        }
    }

    /// Recherche dichotomique du mot qui contient (ou suit) la position cliquée.
    static func wordIndex(at location: Int, in words: [Word]) -> Int? {
        guard !words.isEmpty else { return nil }
        var lo = 0, hi = words.count - 1
        while lo < hi {
            let mid = (lo + hi) / 2
            if NSMaxRange(words[mid].range) <= location { lo = mid + 1 } else { hi = mid }
        }
        return lo
    }

    final class Coordinator {
        var text: String?
        var dark: Bool?
        var highlighted: NSRange?
    }
}

final class ClickableTextView: NSTextView {
    var onClick: ((Int) -> Void)?

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        onClick?(characterIndexForInsertion(at: point))
    }
}

/// Garde le texte à la largeur de la fenêtre quand elle est redimensionnée.
final class OverviewScrollView: NSScrollView {
    override func tile() {
        super.tile()
        if let doc = documentView, doc.frame.width != contentSize.width {
            doc.setFrameSize(NSSize(width: contentSize.width, height: doc.frame.height))
        }
    }
}
