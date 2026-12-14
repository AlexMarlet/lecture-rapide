import AppKit

/// Reçoit le texte sélectionné quand l'utilisateur choisit « Lecture Rapide »
/// dans le menu du clic droit (Services macOS), dans n'importe quelle application.
/// Le nom de la méthode doit correspondre à NSMessage dans Info.plist.
final class ServiceProvider: NSObject {
    private let open: (String, Bool) -> Void

    init(open: @escaping (String, Bool) -> Void) {
        self.open = open
    }

    @objc func readSelection(_ pboard: NSPasteboard,
                             userData: String?,
                             error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        guard let text = pboard.string(forType: .string),
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            error.pointee = "Aucun texte sélectionné." as NSString
            return
        }
        // Sélection faite dans un PDF ouvert dans Aperçu : on relit le PDF avec sa mise en page.
        if Settings.cleanText,
           let url = PDFSource.frontPreviewPDF(),
           let body = PDFSource.cleanSelection(text, in: url) {
            open(body, true)
        } else {
            open(text, false)
        }
    }
}
