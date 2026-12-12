import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Fotka nebo video (nejvýš 15 s) z kamery pro pozadí Story.
struct StoryCameraPicker: UIViewControllerRepresentable {
    enum Picked {
        case photo(UIImage)
        /// Kopie videa v dočasné složce appky.
        case video(URL)
        /// Video se nepodařilo zkopírovat.
        case failed
    }

    static var isAvailable: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    var onPick: (Picked) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.mediaTypes = [UTType.image.identifier, UTType.movie.identifier]
        picker.videoMaximumDuration = StoryMediaPrep.maxVideoSeconds
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: StoryCameraPicker

        init(_ parent: StoryCameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let url = info[.mediaURL] as? URL {
                // Systémový soubor zmizí se zavřením kamery, proto kopie.
                let ext = url.pathExtension.isEmpty ? "mov" : url.pathExtension
                let copy = FileManager.default.temporaryDirectory.appending(path: "story-camera-\(UUID().uuidString).\(ext)")
                if (try? FileManager.default.copyItem(at: url, to: copy)) != nil {
                    parent.onPick(.video(copy))
                } else {
                    parent.onPick(.failed)
                }
            } else if let image = info[.originalImage] as? UIImage {
                parent.onPick(.photo(image))
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
