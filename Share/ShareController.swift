import UIKit
import SwiftUI
import UniformTypeIdentifiers

final class ShareController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let root = AppearanceRoot { ShareForm(context: extensionContext) }
        let host = UIHostingController(rootView: root)
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }
}

private struct ShareForm: View {
    let context: NSExtensionContext?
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
    @State private var bodyText = ""
    @State private var file: LocalFile?
    @State private var busy = true
    @State private var ready = false
    @State private var notice = ""
    @State private var remember = false
    @State private var attempted = false

    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        NavigationStack {
            Form {
                Section(L("An Nod senden", "Send to Nod")) {
                    if let file { Label(file.url.lastPathComponent, systemImage: "doc") }
                    TextField(L("Nachricht", "Message"), text: $bodyText, axis: .vertical).lineLimit(1...7)
                }
                Section(L("Eigener Testzugang der Erweiterung", "Separate test login for the share extension")) {
                    TextField(L("HTTPS-Basisadresse", "HTTPS base URL"), text: serverField)
                        .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                        .onChange(of: address) { _, _ in token = "" }
                    SecureField(L("Nod-Testtoken", "Nod test token"), text: $token)
                    Button(L("Token für diese Adresse laden", "Load token for this address")) {
                        let host = address
                        Task {
                            do {
                                try await DeviceAuth.check()
                                guard address == host else { return }
                                token = Token.read(host) ?? ""
                        notice = token.isEmpty ? L("Kein Token gespeichert.", "No saved token.") : ""
                            } catch { token = ""; notice = L("Gesperrt","Locked") }
                        }
                    }
                    Toggle(L("Token nach Anmeldung sichern", "Save token after signing in"), isOn: $remember)
                    Button(L("Token löschen", "Delete token"), role: .destructive) {
                        token = ""
                        notice = Token.remove(address) ? L("Token entfernt.", "Token removed.") : L("Löschen fehlgeschlagen.", "Couldn’t delete the token.")
                    }
                }
                AppearanceSettings()
                if !notice.isEmpty { Text(notice) }
                if busy { ProgressView() }
                Button(L("An aktuellen Nod-Chat senden", "Send to current Nod chat")) { submit() }
                    .disabled(!ready || attempted || address.isEmpty || token.isEmpty ||
                              (file == nil && bodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty))
            }
            .disabled(busy || attempted)
            .navigationTitle("NodLight")
            .toolbar { Button(L("Schließen", "Close")) { close() }.disabled(busy && ready) }
        }
        .interactiveDismissDisabled(busy && ready)
        .task { await prepare() }
    }

    private func close() {
        file?.remove()
        token = ""
        context?.completeRequest(returningItems: nil, completionHandler: nil)
    }

    @MainActor private func prepare() async {
        defer { busy = false }
        let providers = (context?.inputItems as? [NSExtensionItem] ?? []).flatMap { $0.attachments ?? [] }
        guard providers.count == 1, let provider = providers.first else {
            notice = L("Bitte genau eine Datei, einen Link oder Text auswählen.", "Select one file, link or text item."); return
        }
        do {
            if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier),
               !provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier),
               let url = try await provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) as? URL,
               ["http","https"].contains(url.scheme?.lowercased() ?? "") {
                bodyText = url.absoluteString
            } else if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier),
                      !provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier),
                      let text = try await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) as? String {
                bodyText = text
            } else if let type = provider.registeredTypeIdentifiers.first(where: {
                $0 != UTType.fileURL.identifier && UTType($0)?.conforms(to: .data) == true
            }) {
                file = try await copyFile(provider, type)
            } else if let url = try await provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) as? URL,
                      url.isFileURL {
                file = try await LocalFile.stage(url)
            } else { throw URLError(.unsupportedURL) }
            guard (file?.url.fileSizeForShare ?? 0) <= 8 * 1024 * 1024 else {
                notice = L("Für Dateien über 8 MiB bitte die Haupt-App verwenden.", "Use the main app for files larger than 8 MiB."); return
            }
            ready = true
        } catch { notice = L("Inhalt konnte nicht übernommen werden. Bitte in NodLight öffnen.", "Couldn’t import this item. Open it in NodLight.") }
    }

    private func copyFile(_ provider: NSItemProvider, _ type: String) async throws -> LocalFile {
        try await withCheckedThrowingContinuation { continuation in
            _ = provider.loadFileRepresentation(forTypeIdentifier: type) { source, error in
                do {
                    if let error { throw error }
                    guard let source, source.fileSizeForShare <= 8 * 1024 * 1024 else {
                        throw URLError(.dataLengthExceedsMaximum)
                    }
                    let dest = try temporaryFile(source.lastPathComponent)
                    try FileManager.default.copyItem(at: source, to: dest)
                    continuation.resume(returning: LocalFile(url: dest, mime: UTType(type)?.preferredMIMEType ?? "application/octet-stream"))
                } catch { continuation.resume(throwing: error) }
            }
        }
    }

    private func submit() {
        guard ready, !busy, !attempted else { return }
        busy = true
        Task { @MainActor in
            defer { busy = false }
            do {
                let api = try Nod(address, token: token)
                let owner = try await api.login()
                let state = try await api.read(owner)
                guard let thread = state.threadId else { throw URLError(.badServerResponse) }
                if remember && !Token.save(token, for: address) {
                    notice = L("Token konnte nicht gespeichert werden. Noch nichts gesendet.", "Couldn’t save the token. Nothing was sent."); return
                }
                var ids = [String]()
                if let file { ids.append(try await api.upload(file, account: owner)) }
                attempted = true
                let msg = Nod.Outgoing(threadId: thread, chatClearedAt: state.chatClearedAt,
                                       clientMessageId: UUID().uuidString.lowercased(),
                                       text: bodyText, attachmentIds: ids)
                try await api.send(msg, account: owner)
                close()
            } catch {
                notice = attempted ? L("Versand unklar. Vor erneutem Teilen den Chat prüfen.", "Delivery uncertain. Check the chat before sharing again.") : L("Zugang oder Upload fehlgeschlagen.", "Sign-in or upload failed.")
            }
        }
    }
}

private extension URL {
    var fileSizeForShare: Int {
        (try? resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? Int.max
    }
}
