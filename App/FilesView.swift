import SwiftUI

struct FilesView: View {
    let api: Nod
    let account: String
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var rows = [FilePage.Entry]()
    @State private var cursor: String?
    @State private var loading = false
    @State private var failed = false
    @State private var generation = UUID()

    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        NavigationStack {
            List {
                ForEach(rows) { row in
                    VStack(alignment: .leading) {
                        if row.title != row.artifact.name { Text(row.title).font(.headline) }
                        AttachmentButton(file: row.artifact, api: api, account: account)
                    }.listRowBackground(LightTheme.panel)
                }
                if loading { ProgressView() }
                else if failed {
                    Button(L("Abruf fehlgeschlagen · Erneut versuchen", "Couldn’t load files · Try again")) { Task { await load(cursor) } }
                } else if let cursor {
                    Button(L("Mehr laden", "Load more")) { Task { await load(cursor) } }
                } else if rows.isEmpty { Text(L("Keine Dateien gefunden", "No files found")) }
            }
            .scrollContentBackground(.hidden).background(LightTheme.sky)
            .navigationTitle(L("Dateien", "Files"))
            .searchable(text: $search, prompt: L("In Nod suchen", "Search Nod"))
            .toolbar { Button(L("Fertig", "Done")) { dismiss() } }
            .refreshable { await load(nil) }
            .task(id: search) {
                rows = []; cursor = nil; loading = true
                do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
                await load(nil)
            }
        }
    }

    @MainActor private func load(_ before: String?) async {
        let id = UUID(), term = search
        generation = id
        loading = true
        failed = false
        defer { if generation == id { loading = false } }
        do {
            let page = try await api.files(account: account, query: term, before: before)
            guard id == generation, !Task.isCancelled, term == search else { return }
            var entries = before == nil ? [] : rows
            var known = Set(entries.map(\.id))
            entries.append(contentsOf: page.artifacts.filter { known.insert($0.id).inserted })
            rows = entries
            cursor = page.next
        } catch { if id == generation && !Task.isCancelled { failed = true } }
    }
}
