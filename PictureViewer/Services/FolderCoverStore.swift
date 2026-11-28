import CryptoKit
import Foundation
import UIKit

/// Small JPEG covers for the folder library. Covers are keyed by folder path
/// and live in Caches, so the system may evict them; the app regenerates a
/// missing cover the next time the folder is opened.
@MainActor
final class FolderCoverStore {
    static let shared = FolderCoverStore()

    private let fileManager = FileManager.default
    private let directoryName = "FolderCovers"

    private var directory: URL? {
        guard let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first else {
            return nil
        }
        return caches.appendingPathComponent(directoryName, isDirectory: true)
    }

    func image(forPath path: String) -> UIImage? {
        guard let fileURL = fileURL(forPath: path) else { return nil }
        return UIImage(contentsOfFile: fileURL.path)
    }

    func hasCover(forPath path: String) -> Bool {
        guard let fileURL = fileURL(forPath: path) else { return false }
        return fileManager.fileExists(atPath: fileURL.path)
    }

    @discardableResult
    func save(_ image: UIImage, forPath path: String) -> Bool {
        guard let directory = directory,
              let fileURL = fileURL(forPath: path),
              let data = image.jpegData(compressionQuality: 0.84) else {
            return false
        }

        do {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            try data.write(to: fileURL, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    func delete(forPath path: String) {
        guard let fileURL = fileURL(forPath: path) else { return }
        try? fileManager.removeItem(at: fileURL)
    }

    private func fileURL(forPath path: String) -> URL? {
        guard let directory = directory else { return nil }
        return directory.appendingPathComponent(fileName(forPath: path))
    }

    private func fileName(forPath path: String) -> String {
        let digest = SHA256.hash(data: Data(path.utf8))
        let hash = digest.map { String(format: "%02x", $0) }.joined()
        return "cover-\(hash).jpg"
    }
}
