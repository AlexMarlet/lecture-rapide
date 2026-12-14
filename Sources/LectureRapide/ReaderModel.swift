import Foundation
import LectureRapideCore

/// État d'une session de lecture : texte, mot courant, vitesse, lecture/pause.
final class ReaderModel: ObservableObject {
    let rawText: String

    @Published private(set) var text: String = ""
    @Published private(set) var words: [Word] = []
    @Published private(set) var report = TextCleaner.Report()
    @Published private(set) var isCleaned: Bool
    @Published private(set) var index = 0
    @Published private(set) var isPlaying = false
    @Published var showOverview = false
    /// Le texte vient du PDF relu avec sa mise en page (et non du simple texte copié).
    var fromPDF = false
    @Published private(set) var wpm: Int

    private var timer: Timer?

    init(text: String, clean: Bool = Settings.cleanText, wpm: Int = Settings.wpm) {
        self.rawText = text
        self.isCleaned = clean
        self.wpm = wpm
        rebuild(keepingPosition: false)
    }

    deinit { timer?.invalidate() }

    var currentWord: Word? { words.indices.contains(index) ? words[index] : nil }

    var progress: Double {
        words.count > 1 ? Double(index) / Double(words.count - 1) : 0
    }

    var remainingTime: TimeInterval { Pacing.remaining(from: index, in: words, wpm: wpm) }

    // MARK: Lecture

    func togglePlay() { isPlaying ? pause() : play() }

    func play() {
        guard !words.isEmpty else { return }
        if index >= words.count - 1 { index = 0 }
        isPlaying = true
        scheduleNext()
    }

    func pause() {
        isPlaying = false
        timer?.invalidate()
        timer = nil
    }

    private func scheduleNext() {
        timer?.invalidate()
        guard isPlaying, let word = currentWord else { return }
        let t = Timer(timeInterval: Pacing.duration(for: word, wpm: wpm), repeats: false) { [weak self] _ in
            guard let self else { return }
            if self.index < self.words.count - 1 {
                self.index += 1
                self.scheduleNext()
            } else {
                self.pause()
            }
        }
        // Mode « common » : la lecture continue même pendant un défilement de l'aperçu.
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    // MARK: Navigation

    func jump(to i: Int) {
        guard !words.isEmpty else { return }
        index = min(max(i, 0), words.count - 1)
        if isPlaying { scheduleNext() }
    }

    func step(_ delta: Int) { jump(to: index + delta) }

    func sentence(forward: Bool) {
        jump(to: Pacing.sentenceStart(from: index, in: words, forward: forward))
    }

    func restart() { jump(to: 0) }

    // MARK: Vitesse

    func changeSpeed(by delta: Int) {
        wpm = min(max(wpm + delta, Pacing.minWPM), Pacing.maxWPM)
        Settings.wpm = wpm
    }

    // MARK: Texte nettoyé / brut

    func toggleCleaning() {
        isCleaned.toggle()
        rebuild(keepingPosition: true)
    }

    private func rebuild(keepingPosition: Bool) {
        let ratio = progress
        if isCleaned {
            let result = TextCleaner().cleanWithReport(rawText)
            // Si le nettoyage a tout retiré (texte très court ou atypique), on garde le brut.
            if result.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                text = TextCleaner(options: .raw).clean(rawText)
                report = TextCleaner.Report()
            } else {
                text = result.text
                report = result.report
            }
        } else {
            text = TextCleaner(options: .raw).clean(rawText)
            report = TextCleaner.Report()
        }
        words = Tokenizer.words(in: text)
        index = keepingPosition && words.count > 1 ? Int((ratio * Double(words.count - 1)).rounded()) : 0
        if isPlaying { scheduleNext() }
    }
}
