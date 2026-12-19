import SwiftUI
import PhotosUI
import AVFoundation

struct Camera: UIViewControllerRepresentable {
    let finish: (UIImage?) -> Void
    final class Delegate: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let finish: (UIImage?) -> Void
        init(_ finish: @escaping (UIImage?) -> Void) { self.finish = finish }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { finish(nil) }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            finish(info[.originalImage] as? UIImage)
        }
    }
    func makeCoordinator() -> Delegate { Delegate(finish) }
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ picker: UIImagePickerController, context: Context) {}
}

struct AddMedia: View {
    @Binding var file: LocalFile?
    @Binding var issue: String
    @Binding var picker: Bool
    @Binding var busy: Bool
    @State private var camera = false
    @State private var library = false
    @State private var photo: PhotosPickerItem?

    @Environment(\.locale) private var interfaceLocale
    var body: some View {
        let _ = interfaceLocale.identifier
        Menu {
            Button(L("Dateien", "Files"), systemImage: "folder") { picker = true }
            Button(L("Fotomediathek", "Photo Library"), systemImage: "photo") { library = true }
            Button(L("Kamera", "Camera"), systemImage: "camera") {
                Task {
                    guard UIImagePickerController.isSourceTypeAvailable(.camera),
                          await AVCaptureDevice.requestAccess(for: .video) else {
                        issue = L("Keine Kamera verfügbar. Prüfe die Kamerafreigabe in den Einstellungen.", "Camera unavailable. Check camera access in Settings.")
                        return
                    }
                    camera = true
                }
            }
        } label: { Label(L("Anhang hinzufügen", "Add attachment"), systemImage: "plus").labelStyle(.iconOnly).font(.title3.bold()).frame(width: 48, height: 48).background(LightTheme.panel, in: Circle()).overlay(Circle().stroke(Color.primary.opacity(0.18))) }
        .photosPicker(isPresented: $library, selection: $photo, matching: .images)
        .onChange(of: photo) { _, item in
            guard let item else { return }
            busy = true
            Task {
                defer { busy = false; photo = nil }
                guard let bytes = try? await item.loadTransferable(type: Data.self),
                      bytes.count <= attachmentLimit, let image = UIImage(data: bytes) else {
                    issue = L("Foto konnte nicht geladen werden.", "Couldn’t load the photo."); return
                }
                attach(image)
            }
        }
        .fullScreenCover(isPresented: $camera) {
            Camera { image in
                camera = false
                if let image { attach(image) }
            }.ignoresSafeArea()
        }
    }

    private func attach(_ image: UIImage) {
        do {
            guard let bytes = image.jpegData(compressionQuality: 0.9), bytes.count <= attachmentLimit
            else { throw URLError(.cannotDecodeContentData) }
            let url = try temporaryFile(L("Foto.jpg", "Photo.jpg"))
            try bytes.write(to: url, options: .atomic)
            file?.remove()
            file = LocalFile(url: url, mime: "image/jpeg")
            issue = ""
        } catch { issue = L("Foto konnte nicht angehängt werden.", "Couldn’t attach the photo.") }
    }
}
