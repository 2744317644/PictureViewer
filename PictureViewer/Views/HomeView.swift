import SwiftUI
import UniformTypeIdentifiers

struct HomeView: View {
    @ObservedObject var library: LibraryStore
    @State private var isImporterPresented = false

    var body: some View {
        ZStack {
            background

            ScrollView {
                VStack(alignment: .leading, spacing: 30) {
                    header
                    openFolderCard

                    if !library.recents.isEmpty {
                        recentsSection
                    }

                    footer
                }
                .padding(.horizontal, 22)
                .padding(.top, 34)
                .padding(.bottom, 48)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)

            if library.isLoading {
                loadingOverlay
            }
        }
        .fileImporter(
            isPresented: $isImporterPresented,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            library.handleFileImport(result)
        }
        .animation(.easeInOut(duration: 0.2), value: library.isLoading)
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 9) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 13, weight: .semibold))
                Text("PICTURE VIEWER")
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(2.2)
                Spacer()
                Text("iOS 26")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(.white.opacity(0.08), in: Capsule())
            }
            .foregroundStyle(.white.opacity(0.55))

            Text("让每一张照片\n都值得被慢慢看。")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineSpacing(3)
                .minimumScaleFactor(0.78)
                .lineLimit(2)

            Text("打开“文件”里的任意文件夹，全屏翻页浏览其中的图片。支持子文件夹，也会记住最近打开过的位置。")
                .font(.system(size: 15.5, weight: .regular))
                .foregroundStyle(.white.opacity(0.58))
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var openFolderCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [AppTheme.accent, Color(red: 0.42, green: 0.47, blue: 0.98)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Image(systemName: "folder.fill")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .frame(width: 58, height: 58)
                .shadow(color: AppTheme.accent.opacity(0.32), radius: 18, y: 8)

                VStack(alignment: .leading, spacing: 4) {
                    Text("从文件夹开始")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("照片按文件名自然排序，子文件夹一并扫描")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }

            Button {
                isImporterPresented = true
            } label: {
                HStack(spacing: 9) {
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 16, weight: .semibold))
                    Text("打开文件夹")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(Color(red: 0.04, green: 0.08, blue: 0.15))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    LinearGradient(
                        colors: [Color.white, Color(red: 0.82, green: 0.91, blue: 1.0)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: Capsule()
                )
                .shadow(color: AppTheme.accent.opacity(0.24), radius: 22, y: 10)
            }
            .buttonStyle(.plain)
            .disabled(library.isLoading)

            HStack(spacing: 7) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 10, weight: .semibold))
                Text("仅在本机读取 · 不上传")
                    .font(.system(size: 11.5, weight: .medium))
            }
            .foregroundStyle(.white.opacity(0.37))
        }
        .padding(22)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.18), .white.opacity(0.035)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        }
    }

    private var recentsSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .firstTextBaseline) {
                Text("最近打开")
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)

                Spacer()

                Button("清除") {
                    library.clearRecents()
                }
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.42))
                .buttonStyle(.plain)
            }

            VStack(spacing: 9) {
                ForEach(library.recents) { recent in
                    Button {
                        library.openRecent(recent)
                    } label: {
                        recentRow(recent)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(role: .destructive) {
                            library.removeRecent(recent)
                        } label: {
                            Label("移除记录", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .transition(.opacity)
    }

    private func recentRow(_ recent: RecentFolder) -> some View {
        HStack(spacing: 13) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(AppTheme.accent.opacity(0.13))
                Image(systemName: "folder.fill")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(AppTheme.accent)
            }
            .frame(width: 48, height: 48)

            VStack(alignment: .leading, spacing: 4) {
                Text(recent.name)
                    .font(.system(size: 15.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(recentSubtitle(recent))
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.43))
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.24))
        }
        .padding(12)
        .background(.white.opacity(0.052), in: RoundedRectangle(cornerRadius: 19, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .stroke(.white.opacity(0.065), lineWidth: 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("图片只从你选择的文件夹中读取，不会离开这台设备。", systemImage: "hand.raised.fill")
            Label("支持 JPG、PNG、HEIC、HEIF、GIF、WebP、TIFF、BMP 等格式。", systemImage: "photo.fill")
        }
        .font(.system(size: 11.5))
        .foregroundStyle(.white.opacity(0.3))
        .lineSpacing(2)
        .padding(.top, 2)
    }

    // MARK: - Chrome

    private var background: some View {
        ZStack {
            AppTheme.background

            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.12, blue: 0.24),
                    AppTheme.background,
                    Color(red: 0.06, green: 0.036, blue: 0.10)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(AppTheme.accent.opacity(0.22))
                .frame(width: 430, height: 430)
                .blur(radius: 110)
                .offset(x: 160, y: -300)

            Circle()
                .fill(Color(red: 0.52, green: 0.28, blue: 0.95).opacity(0.2))
                .frame(width: 380, height: 380)
                .blur(radius: 120)
                .offset(x: -180, y: 330)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var loadingOverlay: some View {
        ZStack {
            Color.black.opacity(0.48)
                .ignoresSafeArea()

            VStack(spacing: 15) {
                ProgressView()
                    .controlSize(.large)
                    .tint(.white)

                Text("正在扫描图片…")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)

                Text("图片较多时会花一点时间")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.48))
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

    private func recentSubtitle(_ recent: RecentFolder) -> String {
        let relative = recent.lastOpened.formatted(.relative(presentation: .named))
        return "\(recent.imageCount) 张图片 · \(relative)"
    }
}
