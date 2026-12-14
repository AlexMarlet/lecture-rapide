import AppKit
import SwiftUI
import LectureRapideCore

struct ReaderView: View {
    @ObservedObject var model: ReaderModel

    @AppStorage(Settings.pivotColorKey) private var pivotHex = Settings.defaultPivotHex
    @AppStorage(Settings.fontSizeKey) private var fontSize = Settings.defaultFontSize
    @AppStorage(Settings.darkThemeKey) private var dark = true

    private var background: Color { dark ? Color(white: 0.08) : Color(white: 0.98) }
    private var foreground: Color { dark ? Color(white: 0.93) : Color(white: 0.12) }
    private var secondary: Color { dark ? Color(white: 0.55) : Color(white: 0.45) }
    private var pivotColor: Color { Color(hex: pivotHex) }

    var body: some View {
        ZStack {
            background.ignoresSafeArea()

            VStack(spacing: 0) {
                if model.showOverview {
                    OverviewView(text: model.text,
                                 words: model.words,
                                 currentRange: model.currentWord?.range,
                                 dark: dark,
                                 highlight: NSColor(hex: pivotHex) ?? .systemRed,
                                 onSelectWord: { model.jump(to: $0) })
                } else {
                    Spacer(minLength: 0)
                    wordDisplay
                    Spacer(minLength: 0)
                }
                statusBar
            }
        }
        .preferredColorScheme(dark ? .dark : .light)
    }

    // MARK: Le mot

    private var wordDisplay: some View {
        let parts = model.currentWord?.parts ?? (before: "", pivot: "", after: "")
        let font = Font.system(size: fontSize, weight: .regular, design: .default)
        return VStack(spacing: fontSize * 0.25) {
            guideMark
            HStack(spacing: 0) {
                Text(parts.before)
                    .foregroundColor(foreground)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                Text(parts.pivot)
                    .foregroundColor(pivotColor)
                Text(parts.after)
                    .foregroundColor(foreground)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(font)
            .lineLimit(1)
            guideMark
            if !model.isPlaying {
                Text(model.index == 0 ? "Espace pour lancer la lecture" : "Pause · Espace pour reprendre")
                    .font(.callout)
                    .foregroundColor(secondary)
                    .padding(.top, 8)
            }
        }
        .padding(.horizontal, 24)
    }

    /// Petit repère vertical au-dessus et au-dessous de la lettre centrale.
    private var guideMark: some View {
        Rectangle()
            .fill(secondary.opacity(0.6))
            .frame(width: 2, height: fontSize * 0.3)
    }

    // MARK: Barre d'état

    private var statusBar: some View {
        VStack(spacing: 6) {
            ProgressView(value: model.progress)
                .progressViewStyle(.linear)
                .tint(pivotColor)
            HStack {
                Text("\(model.wpm) mots/min")
                Text("·")
                Text("\(min(model.index + 1, model.words.count)) / \(model.words.count)")
                Text("·")
                Text(Self.format(model.remainingTime))
                Spacer()
                Text(cleaningLabel)
            }
            .font(.caption.monospacedDigit())
            .foregroundColor(secondary)
            Text("Espace pause · ↑↓ vitesse · ←→ mot · ⌥←→ phrase · O aperçu · C texte brut · R début · Échap quitter")
                .font(.caption2)
                .foregroundColor(secondary.opacity(0.8))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var cleaningLabel: String {
        guard model.isCleaned else { return "Texte brut" }
        let source = model.fromPDF ? "Mise en page du PDF · " : ""
        let n = model.report.totalRemoved
        var label = n == 0 ? "Texte nettoyé" : "Nettoyé · \(n) élément\(n > 1 ? "s" : "") retiré\(n > 1 ? "s" : "")"
        if model.report.droppedReferenceSection { label += " · bibliographie ignorée" }
        return source + label
    }

    static func format(_ t: TimeInterval) -> String {
        let s = Int(t.rounded())
        if s < 60 { return "\(s) s restantes" }
        return "\(s / 60) min \(String(format: "%02d", s % 60)) restantes"
    }
}
