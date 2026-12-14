import AppKit
import SwiftUI
import Carbon.HIToolbox
import LectureRapideCore

/// Fenêtre de lecture : affiche le texte mot par mot et gère le clavier.
final class ReaderWindowController: NSWindowController, NSWindowDelegate {
    let model: ReaderModel
    private var keyMonitor: Any?
    var onClose: (() -> Void)?

    init(text: String, fromPDF: Bool = false) {
        model = ReaderModel(text: text)
        model.fromPDF = fromPDF

        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 920, height: 440),
                              styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
                              backing: .buffered,
                              defer: false)
        window.title = "Lecture Rapide"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.minSize = NSSize(width: 560, height: 300)
        window.level = .floating
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenPrimary]
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: ReaderView(model: model))
        window.center()

        super.init(window: window)
        window.delegate = self
        installKeyMonitor()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non utilisé") }

    func present() {
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        if Settings.autoStart {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.model.play() }
        }
    }

    // MARK: Clavier

    private func installKeyMonitor() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.window === self.window else { return event }
            return self.handle(event) ? nil : event
        }
    }

    /// Retourne `true` si la touche a été utilisée.
    private func handle(_ event: NSEvent) -> Bool {
        let option = event.modifierFlags.contains(.option)
        let command = event.modifierFlags.contains(.command)

        switch Int(event.keyCode) {
        case kVK_Escape:
            close()
        case kVK_Space:
            model.togglePlay()
        case kVK_UpArrow:
            model.changeSpeed(by: Pacing.stepWPM)
        case kVK_DownArrow:
            model.changeSpeed(by: -Pacing.stepWPM)
        case kVK_RightArrow:
            if option { model.sentence(forward: true) } else { model.step(1) }
        case kVK_LeftArrow:
            if option { model.sentence(forward: false) } else { model.step(-1) }
        default:
            if command { return false } // laisse passer ⌘W, ⌘Q…
            switch event.charactersIgnoringModifiers?.lowercased() {
            case "o": model.showOverview.toggle()
            case "c": model.toggleCleaning()
            case "r": model.restart()
            default: return false
            }
        }
        return true
    }

    // MARK: NSWindowDelegate

    func windowWillClose(_ notification: Notification) {
        model.pause()
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        onClose?()
    }
}
