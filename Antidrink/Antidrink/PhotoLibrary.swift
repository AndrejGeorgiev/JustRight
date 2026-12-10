import SwiftUI
import UIKit

/// The pictures used in the check-in and the day reminders.
///
/// They are files in the app's folder (`Photos/`). My own photos come built into the app
/// (the MyPhotos folder in the project, not in git). I can add more from my photo library
/// inside the app and delete them there. Each photo has its own quote, set in Settings › Photos.
@MainActor
final class PhotoLibrary: ObservableObject {
    @Published private(set) var photos: [URL] = []

    static var folder: URL {
        Store.folder.appendingPathComponent("Photos", isDirectory: true)
    }


    init() {
        try? FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        seedIfNeeded()
        reload()
    }

    func reload() {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: Self.folder,
            includingPropertiesForKeys: [.creationDateKey],
            options: [.skipsHiddenFiles]
        )) ?? []
        photos = files
            .filter { ["jpg", "jpeg", "png", "heic"].contains($0.pathExtension.lowercased()) }
            .sorted { creationDate($0) < creationDate($1) }
    }

    func randomPhoto() -> URL? {
        photos.randomElement()
    }

    /// Saves a picture picked from the photo library. It is scaled down to keep notifications light.
    func add(imageData: Data) {
        guard let image = UIImage(data: imageData),
              let jpeg = Self.scaled(image, maxSide: 1200).jpegData(compressionQuality: 0.8) else { return }
        let url = Self.folder.appendingPathComponent("\(UUID().uuidString).jpg")
        try? jpeg.write(to: url, options: .atomic)
        reload()
    }

    func delete(_ url: URL) {
        try? FileManager.default.removeItem(at: url)
        if url.lastPathComponent.hasPrefix("my-photo") {
            var deleted = UserDefaults.standard.stringArray(forKey: Self.deletedKey) ?? []
            deleted.append(url.lastPathComponent)
            UserDefaults.standard.set(deleted, forKey: Self.deletedKey)
        }
        reload()
    }

    /// Copies a photo to a temporary file. A notification takes ownership of the file it is
    /// given (it moves it), so it must never get the original.
    func temporaryCopy(of url: URL) -> URL? {
        let copy = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(url.pathExtension)
        do {
            try FileManager.default.copyItem(at: url, to: copy)
            return copy
        } catch {
            return nil
        }
    }

    /// Puts the photos that come with the app (the MyPhotos folder in the project) into the
    /// photo folder, and removes the old sample pictures. A built-in photo I deleted in the app
    /// stays deleted.
    private func seedIfNeeded() {
        let fm = FileManager.default
        let existing = (try? fm.contentsOfDirectory(at: Self.folder, includingPropertiesForKeys: nil)) ?? []
        for url in existing where url.lastPathComponent.hasPrefix("SamplePhoto") {
            try? fm.removeItem(at: url)
        }

        let deleted = Set(UserDefaults.standard.stringArray(forKey: Self.deletedKey) ?? [])
        let bundled = ["jpg", "jpeg", "png", "heic"].flatMap {
            Bundle.main.urls(forResourcesWithExtension: $0, subdirectory: nil) ?? []
        }
        for url in bundled where url.lastPathComponent.hasPrefix("my-photo") && !deleted.contains(url.lastPathComponent) {
            let target = Self.folder.appendingPathComponent(url.lastPathComponent)
            if !fm.fileExists(atPath: target.path) {
                try? fm.copyItem(at: url, to: target)
            }
        }
    }

    private static let deletedKey = "deletedBuiltInPhotos"

    private func creationDate(_ url: URL) -> Date {
        (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
    }

    private static func scaled(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let side = max(image.size.width, image.size.height)
        guard side > maxSide else { return image }
        let factor = maxSide / side
        let size = CGSize(width: image.size.width * factor, height: image.size.height * factor)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
