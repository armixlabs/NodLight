import SwiftUI
import AVFoundation

@MainActor final class Voice: NSObject, ObservableObject, AVAudioRecorderDelegate, AVSpeechSynthesizerDelegate {
    @Published var capturing = false
    @Published var speaking = false
    @Published var dialog = false
    @Published var errorMessage = ""
    @Published var requesting = false
    @Published var elapsed = 0
    var expectedMessage: String?
    private var recorder: AVAudioRecorder?
    private let synthesizer = AVSpeechSynthesizer()
    private var timer: Task<Void,Never>?
    private var generation = UUID()
    private let session = AVAudioSession.sharedInstance()

    func start() async {
        guard !capturing, !requesting else { return }
        stopSpeaking()
        errorMessage = ""
        requesting = true
        defer { requesting = false }
        let current = generation
        guard await AVAudioApplication.requestRecordPermission() else {
            errorMessage = L("Mikrofon in den Einstellungen erlauben.","Allow microphone access in Settings."); return
        }
        guard current == generation, !Task.isCancelled else { return }
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
            let url = try temporaryFile("voice.m4a")
            let recording = try AVAudioRecorder(url: url, settings: [
                AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 24000,
                AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 64000])
            recording.delegate = self
            guard recording.record(forDuration: 301) else { throw URLError(.cannotCreateFile) }
            recorder = recording
            elapsed = 0
            capturing = true
            timer = Task { [weak self] in
                while !Task.isCancelled {
                    do { try await Task.sleep(for: .seconds(1)) } catch { return }
                    guard let self, self.capturing else { return }
                    self.elapsed += 1
                    if self.elapsed >= 300 { self.recorder?.pause(); return }
                }
            }
        } catch {
            reset()
            errorMessage = L("Aufnahme nicht möglich.","Recording unavailable.")
        }
    }

    func finish() -> LocalFile? {
        guard let recorder else { return nil }
        timer?.cancel()
        let duration = recorder.currentTime
        recorder.stop()
        self.recorder = nil
        capturing = false
        try? session.setActive(false, options: .notifyOthersOnDeactivation)
        let file = LocalFile(url: recorder.url, mime: "audio/mp4", voiceNote: true)
        guard duration >= 0.35 else {
            file.remove()
            errorMessage = L("Aufnahme zu kurz.","Recording too short.")
            return nil
        }
        return file
    }

    func readAnswer(_ snapshot: Snapshot) {
        guard dialog, let id = expectedMessage,
              let turn = snapshot.messages.first(where: { $0.id == id })?.turnId,
              let answer = snapshot.messages.last(where: { $0.turnId == turn && $0.role == "assistant" }),
              !answer.text.isEmpty, answer.approval == nil, !capturing else { return }
        expectedMessage = nil
        let utterance = AVSpeechUtterance(string: answer.displayText ?? answer.text)
        utterance.voice = AVSpeechSynthesisVoice(language: AppLanguage.code == "de" ? "de-DE" : "en-US")
        synthesizer.delegate = self
        speaking = true
        synthesizer.speak(utterance)
    }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.speaking = false }
    }
    func stopSpeaking() {
        expectedMessage = nil
        synthesizer.stopSpeaking(at: .immediate)
        speaking = false
    }
    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        Task { @MainActor in
            guard self.recorder === recorder, self.capturing else { return }
            self.timer?.cancel()
            self.errorMessage = L("Aufnahme beendet. Übernehmen oder verwerfen.","Recording ended. Keep or discard it.")
        }
    }

    func reset() {
        generation = UUID()
        finish()?.remove()
        timer?.cancel()
        stopSpeaking()
        dialog = false
    }
}

struct Waiting: View {
    let title: String
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        HStack(spacing: 10) {
            Image("NodMark").resizable().frame(width: 32, height: 32).clipShape(Circle())
            Text(verbatim: title).font(.subheadline).lineLimit(2)
            TimelineView(.animation(minimumInterval: 1.0/24, paused: reduce)) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { i in
                        Circle().fill(LightTheme.accent).frame(width: 6, height: 6)
                            .offset(y: reduce ? 0 : -5 * max(0, sin(t * 6 - Double(i))))
                    }
                }
            }.accessibilityHidden(true)
        }
        .padding(12).background(LightTheme.panel, in: Capsule())
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct PulsingMark: View {
    let active: Bool
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        TimelineView(.animation(minimumInterval: 1.0/24, paused: !active || reduce)) { value in
            let wave = active && !reduce ? (1 + sin(value.date.timeIntervalSinceReferenceDate * 5)) / 2 : 0
            Image("NodMark").resizable().scaledToFit().frame(width: 32, height: 32)
                .clipShape(Circle()).overlay(Circle().stroke(LightTheme.accent.opacity(active ? 0.9 : 0.3)))
                .scaleEffect(1 + 0.09 * wave).shadow(color: LightTheme.accent.opacity(0.55), radius: wave * 7)
        }
    }
}
