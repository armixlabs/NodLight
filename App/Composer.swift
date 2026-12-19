import SwiftUI

struct Composer: View {
    @Binding var file: LocalFile?
    @Binding var draft: String
    @Binding var issue: String
    @Binding var picker: Bool
    @Binding var busy: Bool
    @ObservedObject var voice: Voice
    let blocked: Bool
    let demo: Bool
    let send: () -> Void
    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        VStack(spacing: 6) {
            if !voice.errorMessage.isEmpty { Text(voice.errorMessage).font(.caption).foregroundStyle(.red) }
            if voice.dialog {
                HStack {
                    Text(L("Sprachdialog · Antworten werden vorgelesen","Voice chat · Replies read aloud")).font(.caption)
                    Spacer()
                    Button(L("Beenden","End")) { voice.reset() }
                }
            }
            if voice.capturing {
                HStack {
                    Button(role: .destructive) { voice.reset() } label: { Image(systemName: "trash") }
                        .accessibilityLabel(L("Verwerfen","Discard"))
                    PulsingMark(active: voice.elapsed < 300)
                    Text(String(format: "%d:%02d / 5:00", voice.elapsed / 60, voice.elapsed % 60)).monospacedDigit()
                    Spacer()
                    Button(L("Übernehmen","Keep")) { file = voice.finish() }
                }.frame(minHeight: 48)
            } else {
                HStack(alignment: .bottom, spacing: 8) {
                    AddMedia(file: $file, issue: $issue, picker: $picker, busy: $busy)
                    TextField(demo ? L("Demo-Nachricht","Demo message") : L("Nachricht","Message"), text: $draft, axis: .vertical)
                        .font(.body).textFieldStyle(.plain).lineLimit(1...6)
                        .padding(.horizontal,16).padding(.vertical,11).frame(minHeight: 48)
                        .background(LightTheme.input, in: RoundedRectangle(cornerRadius: 24))
                        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.primary.opacity(0.18)))
                    if busy || voice.requesting { ProgressView().frame(width: 46,height: 48) }
                    else if file != nil || !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Button(action: send) {
                            Image(systemName: "arrow.up").font(.title3.bold()).foregroundStyle(.black)
                                .frame(width: 48,height: 48).background(LightTheme.outgoing, in: Circle())
                        }.disabled(blocked).accessibilityLabel(L("Senden","Send"))
                    } else if voice.speaking {
                        Button { voice.stopSpeaking() } label: { Image(systemName: "stop.fill").frame(width: 48,height: 48) }
                            .accessibilityLabel(L("Vorlesen stoppen","Stop reading"))
                    } else {
                        Button { Task { await voice.start() } } label: {
                            Image(systemName: "mic.fill").font(.title3).frame(width: 48,height: 48)
                                .background(LightTheme.panel, in: Circle())
                        }.disabled(blocked).accessibilityLabel(L("Sprachnachricht","Voice message"))
                    }
                }.disabled(voice.requesting)
            }
        }
    }
}
