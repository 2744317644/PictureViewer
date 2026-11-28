import Foundation
import UniformTypeIdentifiers

enum FolderScannerError: LocalizedError {
    case cannotEnumerate

    var errorDescription: String? {
        switch self {
        case .cannotEnumerate:
            return "无法读取这个文件夹。"
        }
    }
}

/// Recursively collects images from a user-selected folder and sorts them in
/// natural Finder-style order.
enum FolderScanner {
    nonisolated static func scan(folderURL: URL) throws -> [ImageItem] {
        let fileManager = FileManager.default
        let resourceKeys: Set<URLResourceKey> = [
            .isRegularFileKey,
            .isDirectoryKey,
            .contentTypeKey
        ]

        guard let enumerator = fileManager.enumerator(
            at: folderURL,
            includingPropertiesForKeys: Array(resourceKeys),
            options: [.skipsHiddenFiles, .skipsPackageDescendants],
            errorHandler: { _, _ in true }
        ) else {
            throw FolderScannerError.cannotEnumerate
        }

        let rootURL = folderURL.standardizedFileURL
        let rootPath = rootURL.path
        var items: [ImageItem] = []

        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: resourceKeys),
                  values.isRegularFile == true else {
                continue
            }

            let type = values.contentType ?? UTType(filenameExtension: fileURL.pathExtension)
            guard isSupportedImage(type) else { continue }

            let standardizedURL = fileURL.standardizedFileURL
            let path = standardizedURL.path

            var relativePath = path
            if path.hasPrefix(rootPath) {
                relativePath = String(path.dropFirst(rootPath.count))
            }
            relativePath = relativePath.trimmingCharacters(in: CharacterSet(charactersIn: "/"))

            items.append(
                ImageItem(
                    url: standardizedURL,
                    name: standardizedURL.lastPathComponent,
                    relativePath: relativePath
                )
            )
        }

        items.sort { lhs, rhs in
            let comparison = lhs.relativePath.localizedStandardCompare(rhs.relativePath)
            if comparison == .orderedSame {
                return lhs.url.path < rhs.url.path
            }
            return comparison == .orderedAscending
        }

        return items
    }

    private static func isSupportedImage(_ type: UTType?) -> Bool {
        guard let type, type.conforms(to: .image) else { return false }

        // ImageIO cannot render vector formats such as SVG; hide them instead
        // of showing a page that can never load.
        if type.identifier == "public.svg-image" {
            return false
        }

        return true
    }
}
