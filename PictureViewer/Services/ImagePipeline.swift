import Foundation
import ImageIO
import UIKit

/// Decodes local images off the main thread and keeps a small in-memory cache.
/// Images are downsampled with ImageIO so a 50 MP photo never sits fully
/// decoded in memory just to fill an iPhone screen.
private final class ImageMemoryCache: @unchecked Sendable {
    let storage: NSCache<NSURL, UIImage>

    init(countLimit: Int, totalCostLimit: Int) {
        storage = NSCache<NSURL, UIImage>()
        storage.countLimit = countLimit
        storage.totalCostLimit = totalCostLimit
    }
}

final class ImagePipeline: @unchecked Sendable {
    static let shared = ImagePipeline()

    private let fullImageCache = ImageMemoryCache(
        countLimit: 16,
        totalCostLimit: 256 * 1024 * 1024
    )

    private let thumbnailCache = ImageMemoryCache(
        countLimit: 240,
        totalCostLimit: 64 * 1024 * 1024
    )

    private let decodingQueue = DispatchQueue(
        label: "com.linmobai.pictureviewer.image-decoding",
        qos: .userInitiated,
        attributes: .concurrent
    )

    private let fullImageMaxPixelSize: CGFloat = 4096
    private let thumbnailMaxPixelSize: CGFloat = 600

    private init() {}

    func cachedFullImage(for url: URL) -> UIImage? {
        fullImageCache.storage.object(forKey: url as NSURL)
    }

    func cachedThumbnail(for url: URL) -> UIImage? {
        thumbnailCache.storage.object(forKey: url as NSURL)
    }

    func image(for url: URL) async -> UIImage? {
        if let cached = cachedFullImage(for: url) {
            return cached
        }

        return await decode(url: url, maxPixelSize: fullImageMaxPixelSize, cache: fullImageCache)
    }

    func thumbnail(for url: URL) async -> UIImage? {
        if let cached = cachedThumbnail(for: url) {
            return cached
        }

        return await decode(url: url, maxPixelSize: thumbnailMaxPixelSize, cache: thumbnailCache)
    }

    /// Warms the cache around the current page without blocking the UI.
    func preload(urls: [URL]) async {
        for url in urls {
            guard !Task.isCancelled else { return }
            _ = await image(for: url)
        }
    }

    private func decode(
        url: URL,
        maxPixelSize: CGFloat,
        cache: ImageMemoryCache
    ) async -> UIImage? {
        let key = url as NSURL

        return await withCheckedContinuation { continuation in
            decodingQueue.async {
                if let cached = cache.storage.object(forKey: key) {
                    continuation.resume(returning: cached)
                    return
                }

                let decoded = Self.downsample(url: url, maxPixelSize: maxPixelSize)
                if let decoded, let cgImage = decoded.cgImage {
                    let cost = cgImage.bytesPerRow * cgImage.height
                    cache.storage.setObject(decoded, forKey: key, cost: cost)
                }
                continuation.resume(returning: decoded)
            }
        }
    }

    private static func downsample(url: URL, maxPixelSize: CGFloat) -> UIImage? {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions) else {
            return nil
        }

        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(maxPixelSize)
        ]

        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(
            source,
            0,
            thumbnailOptions as CFDictionary
        ) else {
            return nil
        }

        return UIImage(cgImage: cgImage)
    }
}
