import AppKit
import PDFKit
import LectureRapideCore

/// Quand la sélection vient d'un PDF ouvert dans Aperçu, relit ce PDF avec sa mise en page
/// pour écarter proprement les notes de bas de page et les en-têtes.
enum PDFSource {

    /// Chemin du PDF au premier plan dans Aperçu, si c'est l'app active.
    /// La première fois, macOS demande l'autorisation de « contrôler Aperçu ».
    static func frontPreviewPDF() -> URL? {
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.bundleIdentifier == "com.apple.Preview" else { return nil }
        let source = """
        tell application id "com.apple.Preview"
            try
                return path of document of front window
            on error
                try
                    return path of front document
                on error
                    return ""
                end try
            end try
        end tell
        """
        var error: NSDictionary?
        guard let path = NSAppleScript(source: source)?.executeAndReturnError(&error).stringValue,
              path.lowercased().hasSuffix(".pdf"),
              FileManager.default.fileExists(atPath: path) else { return nil }
        return URL(fileURLWithPath: path)
    }

    /// Texte du corps du PDF (sans en-têtes, pieds de page ni notes), mis en cache par fichier.
    private static var cache: (url: URL, modified: Date?, text: String)?

    static func bodyText(of url: URL) -> String? {
        let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
        if let cache, cache.url == url, cache.modified == modified { return cache.text }
        guard let document = PDFDocument(url: url) else { return nil }
        let text = TextCleaner.normalize(PDFLayoutExtractor().bodyText(of: document))
        cache = (url, modified, text)
        return text
    }

    /// Le passage sélectionné, tel qu'il apparaît dans le texte propre du PDF.
    /// Renvoie `nil` si on ne le retrouve pas (on retombera alors sur la sélection brute).
    static func cleanSelection(_ selection: String, in url: URL) -> String? {
        guard let body = bodyText(of: url),
              let range = SelectionLocator.locate(selection: selection, in: body) else { return nil }
        return String(body[range])
    }
}
