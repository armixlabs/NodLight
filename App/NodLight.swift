import SwiftUI
import UIKit
import UniformTypeIdentifiers

@main
struct NodLight: App {
    @UIApplicationDelegateAdaptor(Alerts.self) private var alerts
    init() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("NodLight")
        try? FileManager.default.removeItem(at: directory)
    }
    var body: some Scene {
        WindowGroup { AppearanceRoot { PrivacyGate() } }
    }
}

struct Home: View {
    @AppStorage("language") private var language = "auto"
    @State private var api: Nod?
    @State private var account = ""
    @State private var remember = false
    @State private var notice = ""
    @State private var address = ServerAddress().saved
    private var serverField: Binding<String> {
        Binding(get: { address }, set: { value in
            let cleaned = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if cleaned != address { token = "" }
            address = cleaned
            ServerAddress().update(cleaned)
        })
    }
    @State private var token = ""
    @State private var snapshot: Snapshot?
    @State private var showDemo = false
    @State private var busy = false
    @State private var failed = false
    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        NavigationStack {
            Form {
                Section {
                    BrandHeader().id(language)
                    NavigationLink(L("Einstellungen","Settings")) { Preferences() }
                }
                .listRowBackground(LightTheme.panel)
                Section("Server") {
                    TextField("https://host.example.ts.net", text: serverField)
                        .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    SecureField(L("Nod-Token", "Nod token"), text: $token)
                    Toggle(L("Token im Schlüsselbund sichern", "Save token in Keychain"), isOn: $remember)
                    Button(L("Gespeicherten Token laden", "Load saved token")) {
                        token = Token.read(address) ?? ""
                        notice = token.isEmpty ? L("Kein Token für diese Adresse verfügbar.", "No token found for this address.") : L("Token geladen.", "Token loaded.")
                    }.disabled(address.isEmpty)
                    Button(L("Gespeicherten Token löschen", "Delete saved token"), role: .destructive) {
                        token = ""
                        notice = Token.remove(address) ? L("Kein Token mehr gespeichert.", "No saved token remains.") : L("Löschen fehlgeschlagen.", "Couldn’t delete the token.")
                    }.disabled(address.isEmpty)
                    if !notice.isEmpty { Text(notice).font(.caption) }
                    HStack(spacing: 12) {
                        Button(L("Anmelden", "Sign in")) {
                            busy = true
                            failed = false
                            Task { @MainActor in
                                defer { busy = false; token = "" }
                                do {
                                    let connection = try Nod(address, token: token)
                                    let owner = try await connection.login()
                                    let result = try await connection.read(owner)
                                    api = connection
                                    account = owner
                                    notice = ""
                                    if remember {
                                        notice = Token.save(token, for: address) ? L("Token gesichert.", "Token saved.") : L("Speichern fehlgeschlagen.", "Couldn’t save the token.")
                                    }
                                    snapshot = result
                                }
                                catch { failed = true }
                            }
                        }.buttonStyle(.borderedProminent).tint(LightTheme.outgoing).foregroundStyle(.black)
                        .disabled(token.isEmpty || address.isEmpty)
                        Spacer(minLength: 4)
                        Button { showDemo = true } label: {
                            Text("Demo").font(.footnote).foregroundStyle(.secondary)
                                .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    if busy { ProgressView() }
                    if failed {
                        Text(L("Anmeldung fehlgeschlagen. Prüfe Tailscale, HTTPS-Adresse, Token und Nod-Version.", "Couldn’t sign in. Check Tailscale, the HTTPS address, token and Nod version."))
                            .foregroundStyle(.red)
                    }
                }.listRowBackground(LightTheme.panel).disabled(busy)
                .onChange(of: address) { _, _ in token = ""; notice = ""; failed = false }
                Text("© 2026 ARMIX Labs")
                    .font(.footnote).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            .navigationDestination(isPresented: $showDemo) {
                Conversation(data: .demo, demo: true)
            }
            .scrollContentBackground(.hidden)
            .background(LightTheme.sky)
            .navigationDestination(isPresented: Binding(get: { snapshot != nil }, set: { if !$0 { snapshot = nil; api = nil; account = "" } })) {
                if let snapshot { Conversation(data: snapshot, demo: false, api: api, account: account) }
            }
        }
    }
}

struct Conversation: View {
    @State var data: Snapshot
    let demo: Bool
    var api: Nod? = nil
    var account = ""
    @State private var file: LocalFile?
    @State private var picker = false
    @State private var example: LocalFile?
    @State private var showFile = false
    @State private var sending = false
    @State private var issue = ""
    @State private var offline = false
    @State private var uncertain: Nod.Outgoing?
    @Environment(\.scenePhase) var phase
    @State private var draft = ""
    @State private var pending: UUID?
    @State var connected = false
    @State var live = LiveText()
    @State var refreshID = UUID()
    @StateObject private var network = Connection()
    @State private var files = false
    @State private var jobs = false
    @StateObject private var voice = Voice()
    @State private var awaiting: String?
    @State private var submitting = false
    @State private var timeoutID = UUID()

    private var waiting: Bool {
        live.text.isEmpty && (awaiting != nil || data.running || submitting || pending != nil)
    }

    private func accept(_ next: Snapshot) {
        next.reconcile(&live)
        Alerts.compare(data, next)
        data = next
        if let id = awaiting, let index = next.messages.firstIndex(where: { $0.id == id }) {
            let turn = next.messages[index].turnId
            let answered = next.messages.dropFirst(index + 1).contains {
                $0.role == "assistant" && (turn == nil || $0.turnId == turn)
            }
            if answered || next.turns?.contains(where: { $0.id == turn && !["running","queued"].contains($0.status) }) == true {
                awaiting = nil
            }
        }
        if phase == .active { voice.readAnswer(next) }
    }

    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        ScrollViewReader { reader in
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(data.messages) { item in
                        let mine = item.role == "user"
                        if !(item.displayText ?? item.text).isEmpty {
                        Group {
                            if mine { Text(verbatim: item.displayText ?? item.text) }
                            else { MarkdownView(source: item.displayText ?? item.text) }
                        }
                            .textSelection(.enabled).padding(14)
                            .foregroundStyle(mine ? Color.black : Color.primary)
                            .background(mine ? LightTheme.outgoing : LightTheme.panel,
                                        in: RoundedRectangle(cornerRadius: 19))
                            .padding(mine ? .leading : .trailing, 36)
                            .frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
                        }
                        if let api {
                            ForEach(item.attachments ?? []) { attachment in
                                AttachmentButton(file: attachment, api: api, account: account)
                                    .frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
                            }
                        }
                    }
                    if demo {
                        HStack {
                            Button(L("Testbild", "Sample image"), systemImage: "photo") {
                                do {
                                    let url = try temporaryFile(L("Berge.png", "Mountains.png"))
                                    let config = UIImage.SymbolConfiguration(pointSize: 240)
                                    guard let png = UIImage(systemName: "mountain.2.fill", withConfiguration: config)?
                                        .withTintColor(.systemTeal, renderingMode: .alwaysOriginal).pngData()
                                    else { throw CocoaError(.fileReadUnknown) }
                                    try png.write(to: url)
                                    example = LocalFile(url: url, mime: "image/png")
                                } catch { issue = L("Testbild konnte nicht erstellt werden.", "Couldn’t create the sample image.") }
                            }
                            Button(L("Hörprobe", "Audio sample"), systemImage: "play.circle") {
                                if let url = Bundle.main.url(forResource: "Hoerprobe", withExtension: "wav") {
                                    example = LocalFile(url: url, mime: "audio/wav")
                                } else { issue = L("Hörprobe fehlt.", "Audio sample missing.") }
                            }
                        }.buttonStyle(.bordered)
                    }
                    if waiting {
                        Waiting(title: data.activity?.first?.step ?? (submitting ? L("Wird gesendet","Sending") : L("Nod arbeitet","Waiting for Nod")))
                    }
                    if !live.text.isEmpty {
                        Text(verbatim: live.text).textSelection(.enabled).padding(14)
                            .background(LightTheme.panel, in: RoundedRectangle(cornerRadius: 19))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Color.clear.frame(height: 1).id("end")
                }.padding()
            }
            .defaultScrollAnchor(.bottom)
            .onChange(of: waiting) { _, value in if value { reader.scrollTo("end") } }
            .onChange(of: live.text) { _, _ in reader.scrollTo("end") }
            .onChange(of: data.messages.last?.id) { _, _ in reader.scrollTo("end") }
            .onChange(of: data.messages.last?.text) { _, _ in reader.scrollTo("end") }
        }
        .background(LightTheme.sky)
        .toolbarBackground(LightTheme.navy, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .navigationTitle(demo ? "NodLight · Demo" : "NodLight")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Button {
                    if voice.dialog { voice.reset() } else { voice.dialog = true }
                } label: {
                    HStack(spacing: 6) {
                        PulsingMark(active: waiting || voice.capturing || voice.speaking || !live.text.isEmpty)
                        Text(demo ? "Demo" : "NodLight").font(.headline).foregroundStyle(Color.primary)
                    }
                }
                .accessibilityLabel(L("Sprachdialog umschalten","Toggle voice chat"))
                .disabled(voice.capturing || sending)
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                if api != nil {
                    Button { files = true } label: { Label(L("Dateien","Files"), systemImage: "folder") }
                }
                Button { jobs = true } label: {
                    Label("Dashboard", systemImage: data.requests.isEmpty ? "checklist" : "exclamationmark.circle.fill")
                }.disabled(sending || uncertain != nil || voice.capturing)
            }
        }
        .sheet(isPresented: $files) {
            if let api { FilesView(api: api, account: account) }
        }
        .sheet(isPresented: $jobs) {
            Dashboard(state: $data, api: api, account: account, connected: connected) { task in
                draft += (draft.isEmpty ? "" : "\n") + task
            }
        }
        .onChange(of: phase) { _, value in
            if value == .background { voice.reset() }
        }
        .onDisappear { voice.reset() }
        .onChange(of: data.messages.last?.id) { _, _ in data.reconcile(&live) }
        .task(id: timeoutID) {
            guard awaiting != nil else { return }
            do { try await Task.sleep(for: .seconds(90)) } catch { return }
            if awaiting != nil && !data.running {
                awaiting = nil
                issue = L("Noch keine bestätigte Antwort. Verlauf prüfen.","No confirmed reply yet. Check the chat.")
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                if !demo && !offline && !connected {
                    Text(L("Live-Verbindung wird aufgebaut · Verlauf wird abgerufen", "Connecting to live updates · Loading chat history")).font(.caption)
                }
                if offline { Text(L("Verbindung unterbrochen · Neuer Versuch folgt", "Connection lost · Retrying soon")).font(.caption) }
                if !issue.isEmpty {
                    Text(issue).font(.footnote).foregroundStyle(.red)
                }
                if uncertain != nil {
                    Button(L("Mit gleicher ID wiederholen", "Retry with the same ID")) { transmit() }.disabled(sending)
                    Button(L("Entwurf verwerfen", "Discard draft")) { clearDraft() }.disabled(sending)
                } else {
                    if let file {
                        HStack {
                            Button(file.url.lastPathComponent) { showFile = true }.lineLimit(1)
                            Spacer()
                            Button(L("Entfernen", "Remove")) { file.remove(); self.file = nil }
                        }
                    }
                    Composer(file: $file, draft: $draft, issue: $issue, picker: $picker, busy: $sending,
                             voice: voice, blocked: pending != nil, demo: demo, send: transmit).id(AppLanguage.code)
                }
            }.disabled(sending).padding(.horizontal, 12).padding(.vertical, 8).background(LightTheme.navy)
        }
        .navigationBarBackButtonHidden(sending || voice.capturing)
        .fileImporter(isPresented: $picker, allowedContentTypes: [.data]) { result in
            guard case .success(let url) = result else { return }
            sending = true
            Task {
                defer { sending = false }
                do {
                    let staged = try await LocalFile.stage(url)
                    file?.remove()
                    file = staged
                    issue = ""
                } catch { issue = L("Datei nicht lesbar oder zu groß (max. 90 MiB).", "Can’t read this file or it exceeds 90 MiB.") }
            }
        }
        .sheet(item: $example) { sample in
            MediaSheet(file: sample).onDisappear {
                if sample.mime == "image/png" { sample.remove() }
            }
        }
        .sheet(isPresented: $showFile) { if let file { MediaSheet(file: file) } }
        .task(id: "\(network.revision)-\(phase == .active)") {
            live = LiveText()
            connected = false
            await connect()
        }
        .task(id: "\(refreshID)-\(phase == .active)") {
            guard phase == .active, let api else { return }
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .milliseconds(150))
                    if sending { try await Task.sleep(for: .seconds(1)); continue }
                    let next = try await api.read(account)
                    try Task.checkCancellation()
                    guard next.threadId == data.threadId, next.chatClearedAt == data.chatClearedAt else {
                        issue = L("Chat wurde zurückgesetzt. Bitte neu öffnen.", "This chat was reset. Please reopen it.")
                        return
                    }
                    if !sending {
                        accept(next)
                        offline = false
                        if let previous = uncertain, next.messages.contains(where: { $0.id == previous.clientMessageId }) {
                            clearDraft()
                        }
                    }
                } catch { if Task.isCancelled { return }; offline = true }
                do { try await Task.sleep(for: .seconds(offline ? 8 : (connected ? 25 : 4))) }
                catch { return }
            }
        }
        .task(id: pending) {
            guard let id = pending else { return }
            data.messages.append(.init(id: id.uuidString, role: "assistant", text: ""))
            for word in L("Das ist eine simulierte Antwort. Deine Nachricht bleibt auf diesem Gerät.", "This is a simulated reply. Your message stays on this device.").split(separator: " ") {
                do { try await Task.sleep(for: .milliseconds(130)) } catch { return }
                let index = data.messages.count - 1
                data.messages[index].text += String(word) + " "
            }
            pending = nil
        }
    }

    private var cleanText: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func clearDraft() {
        draft = ""
        file?.remove()
        file = nil
        uncertain = nil
        issue = ""
    }

    private func transmit() {
        guard !sending, !voice.capturing, pending == nil, !cleanText.isEmpty || file != nil else { return }
        if demo {
            let suffix = file.map { " 📎 " + $0.url.lastPathComponent } ?? ""
            data.messages.append(.init(id: UUID().uuidString, role: "user", text: cleanText + suffix))
            clearDraft()
            pending = UUID()
            return
        }
        guard let api, let thread = data.threadId else { issue = L("Keine Unterhaltung verfügbar.", "No conversation available."); return }
        sending = true
        submitting = true
        issue = ""
        Task { @MainActor in
            defer { submitting = false; sending = false }
            do {
                let current = try await api.read(account)
                guard current.threadId == thread, current.chatClearedAt == data.chatClearedAt else {
                    issue = L("Chat wurde zurückgesetzt. Bitte neu öffnen.", "This chat was reset. Please reopen it.")
                    return
                }
                let message: Nod.Outgoing
                if let previous = uncertain {
                    if current.messages.contains(where: { $0.id == previous.clientMessageId }) {
                        accept(current)
                        clearDraft()
                        return
                    }
                    message = previous
                }
                else {
                    var ids: [String] = []
                    if let file, !file.voiceNote { ids.append(try await api.upload(file, account: account)) }
                    message = Nod.Outgoing(threadId: thread, chatClearedAt: data.chatClearedAt,
                                           clientMessageId: UUID().uuidString.lowercased(),
                                           text: cleanText, attachmentIds: ids)
                    uncertain = message
                }
                if let file, file.voiceNote {
                    try await api.sendAudio(file, message: message, account: account)
                } else {
                    try await api.send(message, account: account)
                }
                awaiting = message.clientMessageId
                timeoutID = UUID()
                if voice.dialog { voice.expectedMessage = message.clientMessageId }
                refreshID = UUID()
                clearDraft()
                do { accept(try await api.read(account)); offline = false }
                catch { offline = true }
            } catch {
                issue = uncertain == nil ? L("Abruf oder Upload fehlgeschlagen. Entwurf bleibt erhalten.", "Couldn’t load or upload data. Your draft is still here.")
                    : L("Versand unklar. Prüfe den Verlauf vor einem erneuten Versuch.", "Delivery uncertain. Check the chat before trying again.")
            }
        }
    }
}
