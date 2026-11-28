import SwiftUI
import UIKit

struct HomeView: View {
    @ObservedObject var library: LibraryStore

    @State private var isPickerPresented = false

    private let columns = [
        GridItem(.adaptive(minimum: 148, maximum: 220), spacing: 14)
    ]

    private var totalImages: Int {
        library.folders.reduce(0) { $0 + $1.imageCount }
    }

    private var subtitle: String {
        if library.folders.isEmpty {
            return "添加文件夹，开始整理你的图片"
        }
        return "\(library.folders.count) 个文件夹 · \(totalImages) 张图片"
    }

    var body: some View {
        ZStack {
            background

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header

                    if library.folders.isEmpty {
                        emptyStateCard
                    } else {
                        folderGrid
                    }

                    footer
                }
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 44)
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)

            if library.isLoading {
                loadingOverlay
            }

            if let notice = library.libraryNotice {
                noticeBanner(notice)
            }
        }
        .fullScreenCover(isPresented: $isPickerPresented) {
            FolderPicker(
                onPick: { url in
                    isPickerPresented = false
                    library.addFolder(at: url)
                },
                onCancel: {
                    isPickerPresented = false
                }
            )
            .ignoresSafeArea()
        }
        .animation(.easeInOut(duration: 0.2), value: library.isLoading)
        .animation(.easeInOut(duration: 0.25), value: library.folders)
        .animation(.spring(response: 0.35, dampingFraction: 0.86), value: library.libraryNotice)
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 7) {
                    Image(systemName: "folder.fill")
                        .font(.system(size: 12, weight: .semibold))
                    Text("PICTURE VIEWER")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(2.0)
                }
                .foregroundStyle(.white.opacity(0.42))

                Text("我的文件夹")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text(subtitle)
                    .font(.system(size: 13.5, weight: .regular))
                    .foregroundStyle(.white.opacity(0.48))
            }

            Spacer(minLength: 0)

            Button {
                isPickerPresented = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color(red: 0.04, green: 0.08, blue: 0.15))
                    .frame(width: 46, height: 46)
                    .background(
                        LinearGradient(
                            colors: [Color.white, Color(red: 0.82, green: 0.91, blue: 1.0)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Circle()
                    )
                    .shadow(color: AppTheme.accent.opacity(0.24), radius: 16, y: 8)
            }
            .buttonStyle(.plain)
            .disabled(library.isLoading)
            .accessibilityIdentifier("add-folder-button")
            .accessibilityLabel("添加文件夹")
        }
    }

    // MARK: - Library

    private var folderGrid: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 16) {
            addFolderTile

            ForEach(library.folders) { folder in
                folderCard(folder)
            }
        }
    }

    private var emptyStateCard: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(AppTheme.accent.opacity(0.12))
                    .frame(width: 78, height: 78)

                Image(systemName: "folder.badge.plus")
                    .font(.system(size: 32, weight: .medium))
                    .foregroundStyle(AppTheme.accent)
            }

            VStack(spacing: 7) {
                Text("还没有添加文件夹")
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)

                Text("从“文件”里选择一个存放图片的文件夹，它就会出现在这里。进入目标文件夹后，点右上角“打开”。")
                    .font(.system(size: 13.5))
                    .foregroundStyle(.white.opacity(0.52))
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                isPickerPresented = true
            } label: {
                Label("选择文件夹", systemImage: "folder")
                    .font(.system(size: 15.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(red: 0.04, green: 0.08, blue: 0.15))
                    .padding(.horizontal, 22)
                    .padding(.vertical, 13)
                    .background(
                        LinearGradient(
                            colors: [Color.white, Color(red: 0.82, green: 0.91, blue: 1.0)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Capsule()
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("empty-add-folder-button")

            HStack(spacing: 6) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 9.5, weight: .semibold))
                Text("仅在本机读取 · 不上传")
                    .font(.system(size: 11))
            }
            .foregroundStyle(.white.opacity(0.34))
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 30)
        .padding(.vertical, 34)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(.white.opacity(0.1), lineWidth: 1)
        }
    }

    private var addFolderTile: some View {
        Button {
            isPickerPresented = true
        } label: {
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(AppTheme.accent.opacity(0.13))
                        .frame(width: 52, height: 52)

                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 23, weight: .medium))
                        .foregroundStyle(AppTheme.accent)
                }

                VStack(spacing: 3) {
                    Text("添加文件夹")
                        .font(.system(size: 14.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("从“文件”中选择")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.4))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 202)
            .background(.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(
                        Color.white.opacity(0.18),
                        style: StrokeStyle(lineWidth: 1.2, dash: [7, 6])
                    )
            }
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(library.isLoading)
        .accessibilityIdentifier("add-folder-tile")
        .accessibilityLabel("添加文件夹")
    }

    private func folderCard(_ folder: SavedFolder) -> some View {
        ZStack(alignment: .topTrailing) {
            Button {
                library.openFolder(folder)
            } label: {
                VStack(alignment: .leading, spacing: 11) {
                    FolderCoverView(folder: folder)
                        .frame(height: 128)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(alignment: .bottomLeading) {
                            Text("\(folder.imageCount) 张")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.92))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 4)
                                .background(.black.opacity(0.45), in: Capsule())
                                .padding(8)
                        }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(folder.name)
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        HStack(spacing: 4) {
                            Text("\(folder.imageCount) 张图片")
                            Text("·")
                            Text(folder.lastOpened.formatted(.relative(presentation: .named)))
                        }
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.4))
                        .lineLimit(1)
                    }
                    .padding(.horizontal, 2)
                }
                .padding(9)
                .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(.white.opacity(0.07), lineWidth: 1)
                }
                .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("folder-\(folder.name)")
            .accessibilityLabel("\(folder.name)，\(folder.imageCount) 张图片")

            Menu {
                Button {
                    library.openFolder(folder)
                } label: {
                    Label("打开文件夹", systemImage: "rectangle.stack.fill")
                }

                Divider()

                Button(role: .destructive) {
                    library.removeFolder(folder)
                } label: {
                    Label("从列表移除", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(.black.opacity(0.38), in: Circle())
            }
            .padding(16)
            .accessibilityLabel("管理\(folder.name)")
        }
    }

    // MARK: - Footer and overlays

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("图片只从你添加的文件夹中读取，不会离开这台设备。", systemImage: "hand.raised.fill")
            Label("文件夹里的图片会递归扫描，支持 JPG、PNG、HEIC、HEIF、GIF、WebP、TIFF、BMP 等格式。", systemImage: "photo.fill")
        }
        .font(.system(size: 11.5))
        .foregroundStyle(.white.opacity(0.28))
        .lineSpacing(2)
        .padding(.top, 2)
    }

    private var background: some View {
        ZStack {
            AppTheme.background

            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.11, blue: 0.22),
                    AppTheme.background,
                    Color(red: 0.055, green: 0.033, blue: 0.09)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(AppTheme.accent.opacity(0.2))
                .frame(width: 420, height: 420)
                .blur(radius: 115)
                .offset(x: 170, y: -300)

            Circle()
                .fill(Color(red: 0.52, green: 0.28, blue: 0.95).opacity(0.18))
                .frame(width: 360, height: 360)
                .blur(radius: 120)
                .offset(x: -180, y: 330)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var loadingOverlay: some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()

            VStack(spacing: 15) {
                ProgressView()
                    .controlSize(.large)
                    .tint(.white)

                Text(library.loadingMessage ?? "正在读取文件夹…")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)

                Text("扫描图片并生成封面，图片较多时会花一点时间")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.48))
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 26)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 25, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 25, style: .continuous)
                    .stroke(.white.opacity(0.12), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.35), radius: 30, y: 16)
        }
        .transition(.opacity)
    }

    private func noticeBanner(_ text: String) -> some View {
        VStack {
            Spacer()

            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(AppTheme.accent)
                Text(text)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(.regularMaterial, in: Capsule())
            .overlay {
                Capsule()
                    .stroke(.white.opacity(0.12), lineWidth: 1)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 18)
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .allowsHitTesting(false)
    }
}

// MARK: - Folder cover

private struct FolderCoverView: View {
    let folder: SavedFolder

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    AppTheme.accent.opacity(0.32),
                    Color(red: 0.28, green: 0.19, blue: 0.52).opacity(0.6)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "folder.fill")
                    .font(.system(size: 40, weight: .medium))
                    .foregroundStyle(.white.opacity(0.82))
            }

            LinearGradient(
                colors: [.clear, .black.opacity(0.32)],
                startPoint: .center,
                endPoint: .bottom
            )
        }
        .clipped()
        .task(id: "\(folder.path)#\(folder.lastOpened.timeIntervalSince1970)") {
            image = FolderCoverStore.shared.image(forPath: folder.path)
        }
    }
}
