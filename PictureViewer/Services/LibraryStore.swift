import Combine
import Foundation

struct SavedFolder: Codable, Identifiable, Hashable {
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

private enum ScanIntent {
    case addToLibrary
    case openReader
}

@MainActor
final class LibraryStore: ObservableObject {
    @Published private(set) var images: [ImageItem] = []
    @Published private(set) var folderName = ""
    @Published private(set) var isReaderPresented = false
    @Published private(set) var isLoading = false
    @Published private(set) var folders: [SavedFolder] = []
    @Published private(set) var libraryNotice: String?
    @Published private(set) var loadingMessage: String?
    @Published private(set) var sessionID = UUID()
    @Published var alert: AlertMessage?

    private var scopedURL: URL?
    private var securityScopeActive = false
    private var noticeTask: Task<Void, Never>?
    private let folderLimit = 100

    // Keep the original key so the previous "recents" data migrates into the
    // new folder library automatically.
    private static let libraryStorageKey = "pictureviewer.recent-folders.v1"

    init() {
        folders = Self.loadFolders()
    }

    // MARK: - Folder library

    func addFolder(at url: URL) {
        beginScan(
            url: url,
            bookmark: nil,
            refreshBookmark: false,
            intent: .addToLibrary,
            shouldRememberFolder: true
        )
    }

    func openFolder(_ folder: SavedFolder) {
        guard !isLoading else { return }

        var isStale = false
        do {
            let url = try URL(
                resolvingBookmarkData: folder.bookmark,
                options: [],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            beginScan(
                url: url,
                bookmark: folder.bookmark,
                refreshBookmark: isStale,
                intent: .openReader,
                shouldRememberFolder: true
            )
        } catch {
            removeFolderWithoutNotice(folder)
            alert = AlertMessage(
                title: "无法打开「\(folder.name)」",
                message: "这个文件夹可能已经被移动、删除，或者访问权限已经失效。请重新添加文件夹。"
            )
        }
    }

    func removeFolder(_ folder: SavedFolder) {
        guard !isLoading else { return }
        removeFolderWithoutNotice(folder)
        showNotice("已从文件夹列表移除「\(folder.name)」")
    }

    private func removeFolderWithoutNotice(_ folder: SavedFolder) {
        folders.removeAll { $0.id == folder.id }
        FolderCoverStore.shared.delete(forPath: folder.path)
        saveFolders()
    }

    func closeReader() {
        isReaderPresented = false
        releaseSecurityScope()
    }

    /// Debug-only fixtures used by CI/local UI checks:
    /// `-demo-reader` opens a generated sample folder immediately.
    /// `-demo-library` adds the generated folder to the home library instead.
    func prepareDebugDemoIfRequested() {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        let wantsReader = arguments.contains("-demo-reader")
        let wantsLibrary = arguments.contains("-demo-library")

        guard wantsReader || wantsLibrary,
              let folder = try? DemoFolderFactory.createDemoFolder() else {
            return
        }

        beginScan(
            url: folder,
            bookmark: nil,
            refreshBookmark: false,
            intent: wantsReader ? .openReader : .addToLibrary,
            shouldRememberFolder: wantsLibrary
        )
        #endif
    }

    // MARK: - Scanning

    private func beginScan(
        url: URL,
        bookmark: Data?,
        refreshBookmark: Bool,
        intent: ScanIntent,
        shouldRememberFolder: Bool
    ) {
        guard !isLoading else { return }

        let displayName = Self.displayName(for: url)
        isLoading = true
        loadingMessage = intent == .addToLibrary
            ? "正在添加「\(displayName)」…"
            : "正在打开「\(displayName)」…"
        noticeTask?.cancel()
        libraryNotice = nil
        releaseSecurityScope()

        let didStartScope = url.startAccessingSecurityScopedResource()
        scopedURL = url
        securityScopeActive = didStartScope

        let currentBookmark = (bookmark == nil || refreshBookmark)
            ? (try? url.bookmarkData())
            : bookmark

        Task { [weak self] in
            let outcome: ScanOutcome = await Task.detached(priority: .userInitiated) {
                do {
                    return .success(try FolderScanner.scan(folderURL: url))
                } catch {
                    return .failure(error.localizedDescription)
                }
            }.value

            guard let self else { return }
            await self.finishScan(
                outcome,
                url: url,
                displayName: displayName,
                bookmark: currentBookmark,
                intent: intent,
                shouldRememberFolder: shouldRememberFolder
            )
        }
    }

    private func finishScan(
        _ outcome: ScanOutcome,
        url: URL,
        displayName: String,
        bookmark: Data?,
        intent: ScanIntent,
        shouldRememberFolder: Bool
    ) async {
        switch outcome {
        case .success(let items):
            guard !items.isEmpty else {
                finishWithFailure(
                    title: "没有找到图片",
                    message: "「\(displayName)」里没有可读取的图片。支持 JPG、PNG、HEIC、GIF、WebP、TIFF、BMP 等格式，子文件夹也会一起扫描。"
                )
                return
            }

            if shouldRememberFolder, bookmark == nil {
                finishWithFailure(
                    title: "无法保存文件夹",
                    message: "系统没有返回可持久化的访问权限。请重新选择文件夹，或把文件夹放到本机的“文件”目录后再试。"
                )
                return
            }

            let folderPath = url.standardizedFileURL.path
            await prepareCover(
                for: items.first,
                folderPath: folderPath,
                force: intent == .addToLibrary
            )

            if shouldRememberFolder, let bookmark {
                rememberFolder(
                    url: url,
                    name: displayName,
                    bookmark: bookmark,
                    imageCount: items.count
                )
            }

            isLoading = false
            loadingMessage = nil

            switch intent {
            case .openReader:
                images = items
                folderName = displayName
                sessionID = UUID()
                isReaderPresented = true

            case .addToLibrary:
                releaseSecurityScope()
                showNotice("已添加「\(displayName)」，共 \(items.count) 张图片")
            }

        case .failure(let message):
            finishWithFailure(
                title: "读取文件夹失败",
                message: "\(message)\n请确认这个文件夹仍然可以访问，然后再试一次。"
            )
        }
    }

    private func finishWithFailure(title: String, message: String) {
        isLoading = false
        loadingMessage = nil
        releaseSecurityScope()
        alert = AlertMessage(title: title, message: message)
    }

    private func prepareCover(
        for item: ImageItem?,
        folderPath: String,
        force: Bool
    ) async {
        guard let item else { return }
        if !force, FolderCoverStore.shared.hasCover(forPath: folderPath) {
            return
        }

        guard let thumbnail = await ImagePipeline.shared.thumbnail(for: item.url) else {
            return
        }
        FolderCoverStore.shared.save(thumbnail, forPath: folderPath)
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

    // MARK: - Notices and persistence

    private func showNotice(_ text: String) {
        libraryNotice = text
        noticeTask?.cancel()
        noticeTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled else { return }
            self?.libraryNotice = nil
        }
    }

    @discardableResult
    private func rememberFolder(
        url: URL,
        name: String,
        bookmark: Data,
        imageCount: Int
    ) -> SavedFolder {
        let path = url.standardizedFileURL.path
        let existingID = folders.first { $0.path == path }?.id

        let folder = SavedFolder(
            id: existingID ?? UUID(),
            name: name,
            path: path,
            bookmark: bookmark,
            imageCount: imageCount,
            lastOpened: Date()
        )

        folders.removeAll { $0.path == path }
        folders.insert(folder, at: 0)
        if folders.count > folderLimit {
            folders = Array(folders.prefix(folderLimit))
        }
        saveFolders()
        return folder
    }

    private func saveFolders() {
        guard let data = try? JSONEncoder().encode(folders) else { return }
        UserDefaults.standard.set(data, forKey: Self.libraryStorageKey)
    }

    private static func loadFolders() -> [SavedFolder] {
        guard let data = UserDefaults.standard.data(forKey: libraryStorageKey),
              let decoded = try? JSONDecoder().decode([SavedFolder].self, from: data) else {
            return []
        }
        return decoded.sorted { $0.lastOpened > $1.lastOpened }
    }
}
