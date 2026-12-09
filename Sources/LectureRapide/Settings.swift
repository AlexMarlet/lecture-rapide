import AppKit
import SwiftUI
import LectureRapideCore

/// Réglages mémorisés entre deux lectures (UserDefaults).
enum Settings {
    static let wpmKey = "wpm"
    static let pivotColorKey = "pivotColor"
    static let fontSizeKey = "fontSize"
    static let cleanTextKey = "cleanText"
    static let darkThemeKey = "darkTheme"
    static let autoStartKey = "autoStart"
    static let launchedBeforeKey = "launchedBefore"

    static let defaultWPM = 300
    static let defaultPivotHex = "#E5484D"
    static let defaultFontSize = 56.0

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            wpmKey: defaultWPM,
            pivotColorKey: defaultPivotHex,
            fontSizeKey: defaultFontSize,
            cleanTextKey: true,
            darkThemeKey: true,
            autoStartKey: false,
        ])
    }

    static var wpm: Int {
        get { min(max(UserDefaults.standard.integer(forKey: wpmKey), Pacing.minWPM), Pacing.maxWPM) }
        set { UserDefaults.standard.set(newValue, forKey: wpmKey) }
    }

    static var cleanText: Bool { UserDefaults.standard.bool(forKey: cleanTextKey) }
    static var autoStart: Bool { UserDefaults.standard.bool(forKey: autoStartKey) }
}

extension Color {
    init(hex: String) {
        self.init(nsColor: NSColor(hex: hex) ?? .systemRed)
    }
}

extension NSColor {
    convenience init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        self.init(srgbRed: CGFloat((v >> 16) & 0xFF) / 255,
                  green: CGFloat((v >> 8) & 0xFF) / 255,
                  blue: CGFloat(v & 0xFF) / 255,
                  alpha: 1)
    }

    var hexString: String {
        guard let c = usingColorSpace(.sRGB) else { return Settings.defaultPivotHex }
        return String(format: "#%02X%02X%02X",
                      Int((c.redComponent * 255).rounded()),
                      Int((c.greenComponent * 255).rounded()),
                      Int((c.blueComponent * 255).rounded()))
    }
}

struct SettingsView: View {
    @AppStorage(Settings.wpmKey) private var wpm = Settings.defaultWPM
    @AppStorage(Settings.pivotColorKey) private var pivotHex = Settings.defaultPivotHex
    @AppStorage(Settings.fontSizeKey) private var fontSize = Settings.defaultFontSize
    @AppStorage(Settings.cleanTextKey) private var cleanText = true
    @AppStorage(Settings.darkThemeKey) private var darkTheme = true
    @AppStorage(Settings.autoStartKey) private var autoStart = false

    private var pivotColor: Binding<Color> {
        Binding(get: { Color(hex: pivotHex) },
                set: { pivotHex = NSColor($0).hexString })
    }

    var body: some View {
        Form {
            Section("Lecture") {
                Stepper(value: $wpm, in: Pacing.minWPM...Pacing.maxWPM, step: Pacing.stepWPM) {
                    Text("Vitesse : \(wpm) mots/min")
                }
                Toggle("Démarrer la lecture automatiquement", isOn: $autoStart)
                Toggle("Nettoyer le texte (pages, en-têtes, citations…)", isOn: $cleanText)
            }
            Section("Apparence") {
                ColorPicker("Couleur de la lettre centrale", selection: pivotColor, supportsOpacity: false)
                HStack {
                    Text("Taille du texte")
                    Slider(value: $fontSize, in: 28...120, step: 2)
                    Text("\(Int(fontSize))").monospacedDigit().frame(width: 32)
                }
                Toggle("Thème sombre", isOn: $darkTheme)
            }
            Section("Utilisation") {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Sélectionne du texte dans n'importe quelle app, clic droit, puis « Lecture Rapide » (parfois dans le sous-menu Services).")
                    Text("Ou copie un texte puis ⌥⌘L.")
                    Text("Pendant la lecture : Espace pause · ↑↓ vitesse · ←→ mot · ⌥←→ phrase · O aperçu · C texte brut · Échap quitter.")
                        .foregroundStyle(.secondary)
                }
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
    }
}
