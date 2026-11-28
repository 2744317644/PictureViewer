import SwiftUI
import UIKit

struct ThumbnailGrid: View {
    let images: [ImageItem]
    let onSelect: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selection: Int

    private let initialIndex: Int

    init(images: [ImageItem], initialIndex: Int, onSelect: @escaping (Int) -> Void) {
        self.images = images
        self.onSelect = onSelect
        let safeIndex = images.isEmpty ? 0 : min(max(initialIndex, 0), images.count - 1)
        self.initialIndex = safeIndex
        self._selection = State(initialValue: safeIndex)
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 92, maximum: 148), spacing: 6)],
                        spacing: 6
                    ) {
                        ForEach(images.indices, id: \.self) { index in
                            Button {
                                selection = index
                                onSelect(index)
                                dismiss()
                            } label: {
                                ThumbnailCell(
                                    item: images[index],
                                    index: index,
                                    isSelected: index == selection
                                )
                            }
                            .buttonStyle(.plain)
                            .id(index)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                }
                .scrollIndicators(.hidden)
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        proxy.scrollTo(initialIndex, anchor: .center)
                    }
                }
            }
            .navigationTitle("全部图片")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text("\(images.count) 张")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

private struct ThumbnailCell: View {
    let item: ImageItem
    let index: Int
    let isSelected: Bool

    @State private var image: UIImage?
    @State private var didFail = false

    var body: some View {
        ZStack {
            Color.white.opacity(0.055)

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else if didFail {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 18, weight: .light))
                    .foregroundStyle(.white.opacity(0.35))
            } else {
                ProgressView()
                    .controlSize(.small)
                    .tint(.white.opacity(0.6))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipped()
        .overlay(alignment: .bottomTrailing) {
            Text("\(index + 1)")
                .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(.black.opacity(0.55), in: Capsule())
                .padding(5)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(
                    isSelected ? AppTheme.accent : .white.opacity(0.07),
                    lineWidth: isSelected ? 3 : 1
                )
        }
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .task(id: item.id) {
            if let cached = ImagePipeline.shared.cachedThumbnail(for: item.url) {
                image = cached
                return
            }

            let loaded = await ImagePipeline.shared.thumbnail(for: item.url)
            guard !Task.isCancelled else { return }
            image = loaded
            didFail = loaded == nil
        }
    }
}
