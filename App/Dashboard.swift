import SwiftUI
import LocalAuthentication

struct Dashboard: View {
    @Binding var state: Snapshot
    let api: Nod?
    let account: String
    let connected: Bool
    let compose: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var jobs: [Snapshot.Job]?
    @State private var request = ""
    @State private var stopJob: Snapshot.Job?
    @State private var choice: Snapshot.Line?
    @State private var approving = false
    @State private var busy = false
    @State private var errorMessage = ""
    @State private var handled = Set<String>()
    @State private var showClosed = false

    private var rows: [Snapshot.Job] {
        (jobs ?? state.tasks ?? []).filter { showClosed || !["cancelled","done","failed"].contains($0.status) }
    }
    private func details(_ job: Snapshot.Job) -> [String] {
        [job.now,job.question,job.result].compactMap { $0 }.filter { !$0.isEmpty }
    }
    private func status(_ key: String) -> String {
        ["working":L("In Arbeit","Working"), "queued":L("Eingereiht","Queued"),
         "done":L("Erledigt","Done"), "needs_you":L("Rückfrage","Needs input"),
         "waiting":L("Wartet","Waiting"), "failed":L("Fehlgeschlagen","Failed"),
         "scheduled":L("Geplant","Scheduled"), "cancelled":L("Abgebrochen","Cancelled")][key] ?? key
    }
    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        NavigationStack {
            List {
                NavigationLink(L("Einstellungen","Settings")) { Preferences() }
                Section {
                    Label(api == nil ? "Demo" : (connected ? "Live" : L("Verlauf","History")), systemImage: "network")
                        .foregroundStyle(LightTheme.accent)
                    if let host = api?.root.host { Text(verbatim: host).font(.caption) }
                    ForEach(Array((state.activity ?? []).enumerated()), id: \.offset) { _, item in
                        Text(verbatim: item.step ?? item.title ?? L("In Arbeit","Working"))
                    }
                    if busy { ProgressView() }
                    if !errorMessage.isEmpty { Text(errorMessage).foregroundStyle(.red) }
                }
                Section(L("Freigaben im Chat","Chat approvals")) {
                    if state.requests.isEmpty { Text(L("Keine offenen Freigaben","No pending approvals")) }
                    ForEach(state.requests) { line in
                        if let approval = line.approval {
                            review(line, approval)
                        }
                    }
                }
                Section(L("Aufgabe an Nod","Request a task")) {
                    TextField(L("Aufgabe beschreiben","Describe the task"), text: $request, axis: .vertical)
                    Button(L("Als Chatentwurf öffnen","Open as chat draft")) {
                        compose(L("Lege diese Aufgabe an: ","Create this task: ") + request)
                        dismiss()
                    }.disabled(request.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                Section(L("Aufgaben","Tasks")) {
                    Toggle(L("Abgeschlossene anzeigen","Show closed tasks"), isOn: $showClosed)
                    if rows.isEmpty { Text(L("Keine Aufgaben","No tasks")) }
                    ForEach(rows) { job in
                        DisclosureGroup {
                            ForEach(Array(details(job).enumerated()), id: \.offset) { _, value in
                                Text(verbatim: value)
                            }
                            if api != nil && ["working","waiting","queued","needs_you","scheduled"].contains(job.status) {
                                Button(L("Aufgabe stoppen","Stop task"), role: .destructive) { stopJob = job }
                            }
                        } label: {
                            VStack(alignment: .leading) {
                                Text(verbatim: job.title)
                                Text(status(job.status)).font(.caption).foregroundStyle(LightTheme.accent)
                            }
                        }
                    }
                }
            }
            .disabled(busy)
            .scrollContentBackground(.hidden).background(LightTheme.sky)
            .navigationTitle("Dashboard")
            .toolbar { Button(L("Fertig","Done")) { dismiss() }.disabled(busy) }
            .interactiveDismissDisabled(busy)
            .task(id: state.tasks?.map { $0.id + $0.status }) { await reload() }
            .refreshable { await reload() }
            .alert(L("Aufgabe stoppen?","Stop task?"), isPresented: Binding(get: { stopJob != nil }, set: { if !$0 { stopJob = nil } }), presenting: stopJob) { job in
                Button(L("Stoppen","Stop"), role: .destructive) {
                    perform { api in try await api.stop(job, account: account) }
                }
                Button(L("Abbrechen","Cancel"), role: .cancel) {}
            } message: { job in Text(verbatim: job.title) }
            .alert(approving ? L("Aktion freigeben?","Approve action?") : L("Aktion ablehnen?","Decline action?"),
                   isPresented: Binding(get: { choice != nil }, set: { if !$0 { choice = nil } }), presenting: choice) { line in
                Button(approving ? L("Jetzt freigeben","Approve now") : L("Ablehnen","Decline")) {
                    let yes = approving
                    perform { api in
                        if yes { try await DeviceAuth.check() }
                        try await api.decide(line, approve: yes, state: state, account: account)
                        handled.insert(line.id)
                    }
                }
                Button(L("Abbrechen","Cancel"), role: .cancel) {}
            } message: { line in Text(verbatim: line.approval?.title ?? "") }
        }
    }

    private func review(_ line: Snapshot.Line, _ approval: Approval) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: approval.app + " · " + approval.title).bold()
            Text(verbatim: line.text)
            ForEach(Array((approval.fields ?? []).enumerated()), id: \.offset) { _, field in
                Text(verbatim: field.label + " · " + field.value)
            }
            if let body = approval.body { Text(verbatim: body).textSelection(.enabled) }
            if !approval.reviewable { Text(L("Vorschau unvollständig. Bitte direkt in Nod prüfen.","Incomplete preview. Review in Nod.")).font(.caption) }
            HStack {
                Button(L("Ablehnen","Decline"), role: .destructive) { approving = false; choice = line }
                Button(L("Freigeben","Approve")) { approving = true; choice = line }.disabled(!approval.reviewable)
            }.buttonStyle(.bordered).disabled(handled.contains(line.id) || api == nil)
        }.padding(.vertical, 6)
    }

    @MainActor private func reload() async {
        guard let api else { return }
        do {
            let result = try await api.tasks(account)
            if !Task.isCancelled { jobs = result }
        } catch { if !Task.isCancelled { jobs = nil; errorMessage = L("Nur Chat-Aufgaben verfügbar.","Only chat tasks available.") } }
    }

    private func perform(_ action: @escaping @MainActor (Nod) async throws -> Void) {
        guard let api, !busy else { return }
        busy = true
        errorMessage = ""
        Task { @MainActor in
            defer { busy = false }
            do {
                try await action(api)
                let updated = try await api.read(account)
                if updated.threadId == state.threadId, updated.chatClearedAt == state.chatClearedAt { state = updated }
                await reload()
            } catch { errorMessage = L("Status unklar. Vor einem weiteren Versuch Nod prüfen.","Status unknown. Check Nod before retrying.") }
        }
    }
}
