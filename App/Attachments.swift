import SwiftUI
import UniformTypeIdentifiers
import QuickLook
import AVKit

struct MediaSheet: View {
    let file: LocalFile
    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer?
    @State private var unsupported = false
    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        NavigationStack {
            VStack(spacing: 20) {
                if file.mime.hasPrefix("audio/") {
                    Image(systemName: "waveform").font(.largeTitle).foregroundStyle(LightTheme.accent)
                    if let player {
                        VideoPlayer(player: player).frame(height: 180)
                        HStack {
                            Button(L("Abspielen", "Play")) { player.play() }
                            Button("Pause") { player.pause() }
                            Button(L("Von vorn", "Restart")) { player.seek(to: .zero) }
                        }.buttonStyle(.bordered)
                    } else if unsupported {
                        Text(L("Dieses Audioformat lässt sich auf dem Gerät nicht abspielen.", "This device can’t play this audio format."))
                    } else { ProgressView() }
                } else if QLPreviewController.canPreview(file.url as NSURL) {
                    Preview(url: file.url)
                } else {
                    ContentUnavailableView { Label(L("Keine Vorschau", "No preview available"), systemImage: "doc") }
                }
                ShareLink(item: file.url) { Label(L("Sichern oder teilen", "Save or share"), systemImage: "square.and.arrow.up") }
                    .padding(.bottom)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(LightTheme.sky)
            .navigationTitle(file.url.lastPathComponent)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button(L("Fertig", "Done")) { dismiss() } }
        }
        .task {
            guard file.mime.hasPrefix("audio/") else { return }
            let asset = AVURLAsset(url: file.url)
            guard (try? await asset.load(.isPlayable)) == true else { unsupported = true; return }
            player = AVPlayer(playerItem: AVPlayerItem(asset: asset))
        }
        .onDisappear { player?.pause(); player = nil }
    }
}

private struct Preview: UIViewControllerRepresentable {
    let url: URL
    final class Source: NSObject, QLPreviewControllerDataSource {
        let url: URL
        init(_ url: URL) { self.url = url }
        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }
        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
            url as NSURL
        }
    }
    func makeCoordinator() -> Source { Source(url) }
    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }
    func updateUIViewController(_ controller: QLPreviewController, context: Context) {}
}

struct AttachmentButton: View {
    let file: Attachment
    let api: Nod
    let account: String
    @State private var loading = false
    @State private var failed = false
    @State private var preview: LocalFile?
    @State private var cached: LocalFile?
    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        Button {
            guard !loading else { return }
            loading = true
            Task {
                defer { loading = false }
                do {
                    let url = try await api.download(file, account: account)
                    let local = LocalFile(url: url, mime: file.mimeType)
                    cached = local
                    preview = local
                } catch { failed = true }
            }
        } label: {
            HStack {
                if loading { ProgressView() } else { Image(systemName: file.icon) }
                VStack(alignment: .leading) {
                    Text(file.name).lineLimit(2)
                    Text(ByteCountFormatter.string(fromByteCount: Int64(file.size), countStyle: .file))
                        .font(.caption)
                }
            }
        }
        .buttonStyle(.bordered).disabled(loading)
        .sheet(item: $preview, onDismiss: { cached?.remove(); cached = nil }) { MediaSheet(file: $0) }
        .alert(L("Datei nicht verfügbar. Prüfe Verbindung und Größe (max. 90 MiB).", "File unavailable. Check your connection and the file size (90 MiB maximum)."), isPresented: $failed) {
            Button("OK") {}
        }
    }
}
