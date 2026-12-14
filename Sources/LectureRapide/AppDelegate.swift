import AppKit
import SwiftUI
import Carbon.HIToolbox
import UniformTypeIdentifiers

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var serviceProvider: ServiceProvider?
    private var hotKey: HotKey?
    private var readers: [ReaderWindowController] = []
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Settings.registerDefaults()

        // 1. Service « Lecture Rapide » dans le clic droit de toutes les applications.
        let provider = ServiceProvider { [weak self] text, fromPDF in self?.openReader(with: text, fromPDF: fromPDF) }
        NSApp.servicesProvider = provider
        NSUpdateDynamicServices()
        serviceProvider = provider

        // 2. Raccourci global ⌥⌘L : lit le texte du presse-papiers.
        hotKey = HotKey(keyCode: kVK_ANSI_L, modifiers: cmdKey | optionKey) { [weak self] in
            self?.readClipboard()
        }

        // 3. Icône dans la barre de menus.
        setUpStatusItem()

        if !UserDefaults.standard.bool(forKey: Settings.launchedBeforeKey) {
            UserDefaults.standard.set(true, forKey: Settings.launchedBeforeKey)
            showWelcome()
        }
    }

    // MARK: Lecture

    func openReader(with text: String, fromPDF: Bool = false) {
        let controller = ReaderWindowController(text: text, fromPDF: fromPDF)
        controller.onClose = { [weak self, weak controller] in
            guard let self, let controller else { return }
            // Libère la fenêtre après sa fermeture (on sort d'abord de l'appel en cours).
            DispatchQueue.main.async { self.readers.removeAll { $0 === controller } }
        }
        readers.append(controller)
        controller.present()
    }

    @objc func readClipboard() {
        guard let text = NSPasteboard.general.string(forType: .string),
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            NSSound.beep()
            return
        }
        openReader(with: text)
    }

    @objc func openPDFFile() {
        NSApp.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf]
        panel.allowsMultipleSelection = false
        panel.message = "Choisis un PDF à lire (en-têtes, pieds de page et notes seront ignorés)"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let text = PDFSource.bodyText(of: url),
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            let alert = NSAlert()
            alert.messageText = "Impossible de lire ce PDF"
            alert.informativeText = "Il ne contient peut-être pas de texte (PDF scanné sans reconnaissance de caractères)."
            alert.runModal()
            return
        }
        openReader(with: text, fromPDF: true)
    }

    // MARK: Barre de menus

    private func setUpStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            let image = NSImage(systemSymbolName: "hare", accessibilityDescription: "Lecture Rapide")
            image?.isTemplate = true
            button.image = image
            button.toolTip = "Lecture Rapide"
        }

        let menu = NSMenu()
        let read = NSMenuItem(title: "Lire le presse-papiers", action: #selector(readClipboard), keyEquivalent: "l")
        read.keyEquivalentModifierMask = [.command, .option]
        read.target = self
        menu.addItem(read)

        let openPDF = NSMenuItem(title: "Ouvrir un PDF…", action: #selector(openPDFFile), keyEquivalent: "o")
        openPDF.target = self
        menu.addItem(openPDF)

        let settings = NSMenuItem(title: "Réglages…", action: #selector(showSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)

        let help = NSMenuItem(title: "Activer le clic droit…", action: #selector(showWelcome), keyEquivalent: "")
        help.target = self
        menu.addItem(help)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quitter Lecture Rapide", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        item.menu = menu
        statusItem = item
    }

    @objc func showSettings() {
        if settingsWindow == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
            window.title = "Réglages – Lecture Rapide"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    @objc func showWelcome() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Lecture Rapide est prête"
        alert.informativeText = """
        Sélectionne du texte dans n'importe quelle application (Aperçu, Safari, Mail, Word…), fais un clic droit et choisis « Lecture Rapide ». Selon l'app, il se trouve directement dans le menu ou dans le sous-menu « Services ».

        Si l'option n'apparaît pas : Réglages Système › Clavier › Raccourcis clavier › Services › Texte, puis coche « Lecture Rapide ». Tu peux aussi copier un texte et appuyer sur ⌥⌘L.

        L'icône du lièvre dans la barre de menus donne accès aux réglages.
        """
        alert.addButton(withTitle: "Compris")
        alert.addButton(withTitle: "Ouvrir les réglages Clavier")
        if alert.runModal() == .alertSecondButtonReturn,
           let url = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }
}
