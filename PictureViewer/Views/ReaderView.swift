import SwiftUI

struct ReaderView: View {
    @ObservedObject var library: LibraryStore

    @State private var visiblePage: Int? = 0
    @State private var pageIndex = 0
    @State private var isChromeVisible = true
    @State private var isZoomed = false
    @State private var isGridPresented = false

    private var images: [ImageItem] { library.images }

    private var currentItem: ImageItem? {
        guard images.indices.contains(pageIndex) else { return nil }
        return images[pageIndex]
    }

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            pager

            if isChromeVisible {
                chrome
            }
        }
        .background(Color.black)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .sheet(isPresented: $isGridPresented) {
            ThumbnailGrid(
                images: images,
                initialIndex: pageIndex
            ) { index in
                go(to: index)
            }
            .preferredColorScheme(.dark)
        }
        .onAppear {
            preloadNeighbors()
        }
        .onChange(of: visiblePage) { _, newValue in
            guard let newValue,
                  newValue != pageIndex,
                  images.indices.contains(newValue) else {
                return
            }

            pageIndex = newValue
            isZoomed = false
            preloadNeighbors()
        }
    }

    // MARK: - Pager

    private var pager: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(images.indices, id: \.self) { index in
                    ReaderPage(
                        item: images[index],
                        isActive: index == pageIndex,
                        onSingleTap: toggleChrome,
                        onZoomChanged: { zoomed in
                            guard index == pageIndex, isZoomed != zoomed else { return }
                            isZoomed = zoomed
                        }
                    )
                    .containerRelativeFrame([.horizontal, .vertical])
                    .id(index)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $visiblePage)
        .scrollIndicators(.hidden)
        .scrollDisabled(isZoomed)
        .ignoresSafeArea()
    }

    // MARK: - Chrome

    private var chrome: some View {
        ZStack {
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [.black.opacity(0.72), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 180)

                Spacer(minLength: 0)

                LinearGradient(
                    colors: [.clear, .black.opacity(0.82)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 210)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 0)
                bottomBar
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 8)
        }
        .transition(.opacity)
        .allowsHitTesting(true)
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            circleButton(systemName: "xmark", accessibilityLabel: "关闭") {
                library.closeReader()
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(library.folderName)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Text(currentItem?.name ?? " ")
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundStyle(.white.opacity(0.56))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            circleButton(systemName: "square.grid.2x2", accessibilityLabel: "全部图片") {
                isGridPresented = true
            }
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 12) {
            navigationButton(
                systemName: "chevron.left",
                accessibilityLabel: "上一张",
                isDisabled: pageIndex <= 0
            ) {
                go(to: pageIndex - 1)
            }

            Spacer(minLength: 10)

            VStack(spacing: 2) {
                Text("\(pageIndex + 1) / \(images.count)")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)

                Text("轻点画面隐藏工具栏")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.42))
            }

            Spacer(minLength: 10)

            navigationButton(
                systemName: "chevron.right",
                accessibilityLabel: "下一张",
                isDisabled: pageIndex >= images.count - 1
            ) {
                go(to: pageIndex + 1)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: 560)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(.white.opacity(0.13), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.28), radius: 20, y: 10)
        .frame(maxWidth: .infinity)
    }

    private func circleButton(
        systemName: String,
        accessibilityLabel: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(.ultraThinMaterial, in: Circle())
                .overlay {
                    Circle()
                        .stroke(.white.opacity(0.15), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }

    private func navigationButton(
        systemName: String,
        accessibilityLabel: String,
        isDisabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(.white.opacity(0.08), in: Circle())
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.25 : 1)
        .accessibilityLabel(accessibilityLabel)
    }

    // MARK: - Actions

    private func toggleChrome() {
        withAnimation(.easeInOut(duration: 0.18)) {
            isChromeVisible.toggle()
        }
    }

    private func go(to index: Int) {
        guard images.indices.contains(index) else { return }

        isZoomed = false
        pageIndex = index

        withAnimation(.snappy(duration: 0.26)) {
            visiblePage = index
        }

        preloadNeighbors()
    }

    private func preloadNeighbors() {
        guard !images.isEmpty else { return }

        let candidates = [pageIndex - 2, pageIndex - 1, pageIndex + 1, pageIndex + 2]
        let urls = candidates
            .filter { images.indices.contains($0) }
            .map { images[$0].url }

        guard !urls.isEmpty else { return }

        Task(priority: .utility) {
            await ImagePipeline.shared.preload(urls: urls)
        }
    }
}

// MARK: - Page

private struct ReaderPage: View {
    let item: ImageItem
    let isActive: Bool
    let onSingleTap: () -> Void
    let onZoomChanged: (Bool) -> Void

    @State private var image: UIImage?
    @State private var didFail = false
    @State private var attempt = 0

    var body: some View {
        ZStack {
            Color.black
                .contentShape(Rectangle())
                .onTapGesture(perform: onSingleTap)

            if let image {
                ZoomableImageView(
                    image: image,
                    isActive: isActive,
                    onSingleTap: onSingleTap,
                    onZoomChanged: onZoomChanged
                )
            } else if didFail {
                failureView
            } else {
                ProgressView()
                    .controlSize(.large)
                    .tint(.white.opacity(0.85))
            }
        }
        .task(id: "\(item.id.absoluteString)#\(attempt)") {
            await loadImage()
        }
    }

    private var failureView: some View {
        VStack(spacing: 13) {
            Image(systemName: "photo.badge.exclamationmark")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(.white.opacity(0.55))

            Text("无法读取这张图片")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.85))

            Text(item.name)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.42))
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Button("重试") {
                didFail = false
                image = nil
                attempt += 1
            }
            .buttonStyle(.bordered)
            .tint(.white)
            .controlSize(.small)
        }
        .padding(28)
    }

    private func loadImage() async {
        if let cached = ImagePipeline.shared.cachedFullImage(for: item.url) {
            image = cached
            didFail = false
            return
        }

        let loaded = await ImagePipeline.shared.image(for: item.url)
        guard !Task.isCancelled else { return }

        image = loaded
        didFail = loaded == nil
    }
}
