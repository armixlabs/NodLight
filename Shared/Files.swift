import Foundation
import UniformTypeIdentifiers

let attachmentLimit = 90 * 1024 * 1024

struct Attachment: Decodable, Identifiable {
    let id, name, mimeType: String
    let size: Int
    var icon: String {
        if mimeType.hasPrefix("image/") { return "photo" }
        if mimeType.hasPrefix("audio/") { return "play.circle" }
        return "doc"
    }
}

func temporaryFile(_ name: String) throws -> URL {
    let manager = FileManager.default
    let folder = manager.temporaryDirectory.appendingPathComponent("NodLight")
        .appendingPathComponent(UUID().uuidString)
    let blocked = CharacterSet.controlCharacters.union(CharacterSet(charactersIn: "/\\:\""))
    let clean = name.components(separatedBy: blocked).joined(separator: "_")
    guard !clean.isEmpty, clean != ".", clean != "..", clean.utf8.count <= 255
    else { throw CocoaError(.fileWriteInvalidFileName) }
    try manager.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder.appendingPathComponent(clean)
}

struct LocalFile: Identifiable {
    let url: URL
    let mime: String
    var voiceNote = false
    var id: URL { url }
    func remove() { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

    static func stage(_ source: URL) async throws -> LocalFile {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        let info = try source.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey])
        guard info.isRegularFile == true, info.isSymbolicLink != true,
              let bytes = info.fileSize, (1...attachmentLimit).contains(bytes)
        else { throw URLError(.dataLengthExceedsMaximum) }
        let target = try temporaryFile(source.lastPathComponent)
        try FileManager.default.copyItem(at: source, to: target)
        let type = UTType(filenameExtension: target.pathExtension)
        return LocalFile(url: target, mime: type?.preferredMIMEType ?? "application/octet-stream")
    }
}

