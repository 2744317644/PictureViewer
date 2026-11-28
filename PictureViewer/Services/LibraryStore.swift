import Combine
import Foundation

struct RecentFolder: Codable, Identifiable, Hashable {
    let id: UUID
    var name: String
    var path: String
    var bookmark: Data
    var imageCount: Int
    var lastOpened: Date
}

struct AlertMessage: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

private enum ScanOutcome: Sendable {
    case success([ImageItem])
    case failure(String)
}

@MainActor
final class LibraryStore: ObservableObject {
    @Published private(set) var images: [ImageItem] = []
    @Published private(set) var folderName = ""
    @Published private(set) var isReaderPresented = false
    @Published private(set) var isLoading = false
    @Published private(set) var recents: [RecentFolder] = []
    @Published private(set) var sessionID = UUID()
    @Published var alert: AlertMessage?

    private var scopedURL: URL?
    private var securityScopeActive = false
    private let recentLimit = 8

    private static let recentsStorageKey = "pictureviewer.recent-folders.v1"

    init() {
        recents = Self.loadRecents()
    }

    // MARK: - Opening folders

    func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let folderURL = urls.first else { return }
            startScan(url: folderURL, bookmark: nil)
        case .failure(let error):
            let nsError = error as NSError
            if nsError.domain == NSCocoaErrorDomain, nsError.code == NSUserCancelledError {
                return
            }
            alert = AlertMessage(
                title: "无法打开文件夹",
                message: error.localizedDescription
            )
        }
    }

    func openRecent(_ recent: RecentFolder) {
        guard !isLoading else { return }

        var isStale = false
        do {
            let url = try URL(
                resolvingBookmarkData: recent.bookmark,
                options: [],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            startScan(url: url, bookmark: recent.bookmark, refreshBookmark: isStale)
        } catch {
            removeRecent(recent)
            alert = AlertMessage(
                title: "无法打开「\(recent.name)」",
                message: "这个文件夹可能已经被移动、删除，或者访问权限已经失效。请重新选择文件夹。"
            )
        }
    }

    func closeReader() {
        isReaderPresented = false
        releaseSecurityScope()
    }

    /// Debug-only fixture used by CI/local UI checks: launching with
    /// `-demo-reader` generates a temporary sample folder and opens it.
    func prepareDebugDemoIfRequested() {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-demo-reader"),
              let folder = try? DemoFolderFactory.createDemoFolder() else {
            return
        }
        startScan(url: folder, bookmark: nil, shouldRememberFolder: false)
        #endif
    }

    private func startScan(
        url: URL,
        bookmark: Data?,
        refreshBookmark: Bool = false,
        shouldRememberFolder: Bool = true
    ) {
        guard !isLoading else { return }

        isLoading = true
        releaseSecurityScope()

        let didStartScope = url.startAccessingSecurityScopedResource()
        scopedURL = url
        securityScopeActive = didStartScope

        let currentBookmark = (bookmark == nil || refreshBookmark)
            ? (try? url.bookmarkData())
            : bookmark

        let displayName = Self.displayName(for: url)

        Task { [weak self] in
            let outcome: ScanOutcome = await Task.detached(priority: .userInitiated) {
                do {
                    return .success(try FolderScanner.scan(folderURL: url))
                } catch {
                    return .failure(error.localizedDescription)
                }
            }.value

            guard let self else { return }
            self.finishScan(
                outcome,
                url: url,
                displayName: displayName,
                bookmark: currentBookmark,
                shouldRememberFolder: shouldRememberFolder
            )
        }
    }

    private func finishScan(
        _ outcome: ScanOutcome,
        url: URL,
        displayName: String,
        bookmark: Data?,
        shouldRememberFolder: Bool
    ) {
        isLoading = false

        switch outcome {
        case .success(let items):
            guard !items.isEmpty else {
                releaseSecurityScope()
                alert = AlertMessage(
                    title: "没有找到图片",
                    message: "「\(displayName)」里没有可读取的图片。支持 JPG、PNG、HEIC、GIF、WebP、TIFF、BMP 等格式，子文件夹也会一起扫描。"
                )
                return
            }

            images = items
            folderName = displayName
            sessionID = UUID()
            isReaderPresented = true

            if shouldRememberFolder, let bookmark {
                rememberFolder(
                    url: url,
                    name: displayName,
                    bookmark: bookmark,
                    imageCount: items.count
                )
            }

        case .failure(let message):
            releaseSecurityScope()
            alert = AlertMessage(
                title: "读取文件夹失败",
                message: "\(message)\n请确认这个文件夹仍然可以访问，然后再试一次。"
            )
        }
    }

    private func releaseSecurityScope() {
        if securityScopeActive {
            scopedURL?.stopAccessingSecurityScopedResource()
        }
        securityScopeActive = false
        scopedURL = nil
    }

    private static func displayName(for url: URL) -> String {
        let name = url.lastPathComponent
        return name.isEmpty ? "所选文件夹" : name
    }

    // MARK: - Recents

    private func rememberFolder(
        url: URL,
        name: String,
        bookmark: Data,
        imageCount: Int
    ) {
        let path = url.standardizedFileURL.path
        recents.removeAll { $0.path == path }

        let recent = RecentFolder(
            id: UUID(),
            name: name,
            path: path,
            bookmark: bookmark,
            imageCount: imageCount,
            lastOpened: Date()
        )
        recents.insert(recent, at: 0)
        if recents.count > recentLimit {
            recents = Array(recents.prefix(recentLimit))
        }
        saveRecents()
    }

    func removeRecent(_ recent: RecentFolder) {
        recents.removeAll { $0.id == recent.id }
        saveRecents()
    }

    func clearRecents() {
        recents = []
        UserDefaults.standard.removeObject(forKey: Self.recentsStorageKey)
    }

    private func saveRecents() {
        guard let data = try? JSONEncoder().encode(recents) else { return }
        UserDefaults.standard.set(data, forKey: Self.recentsStorageKey)
    }

    private static func loadRecents() -> [RecentFolder] {
        guard let data = UserDefaults.standard.data(forKey: recentsStorageKey),
              let decoded = try? JSONDecoder().decode([RecentFolder].self, from: data) else {
            return []
        }
        return decoded.sorted { $0.lastOpened > $1.lastOpened }
    }
}
