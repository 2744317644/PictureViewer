import SwiftUI
import UIKit

/// A UIKit-backed image view that supports pinch-to-zoom, panning while
/// zoomed, and double-tap to zoom. Its pan recognizer is disabled at 1x so the
/// surrounding SwiftUI pager can receive horizontal swipe gestures.
struct ZoomableImageView: UIViewRepresentable {
    let image: UIImage
    let isActive: Bool
    let onSingleTap: () -> Void
    let onZoomChanged: (Bool) -> Void

    func makeUIView(context: Context) -> ZoomingScrollView {
        let view = ZoomingScrollView()
        view.onSingleTap = onSingleTap
        view.onZoomChanged = onZoomChanged
        view.display(image)
        return view
    }

    func updateUIView(_ uiView: ZoomingScrollView, context: Context) {
        uiView.onSingleTap = onSingleTap
        uiView.onZoomChanged = onZoomChanged
        uiView.display(image)

        if !isActive {
            uiView.resetZoom(animated: false)
        }
    }
}

final class ZoomingScrollView: UIScrollView, UIScrollViewDelegate {
    private let imageView = UIImageView()
    private var currentImage: UIImage?
    private var lastLaidOutSize: CGSize = .zero
    private var lastReportedZoomState = false

    var onSingleTap: (() -> Void)?
    var onZoomChanged: ((Bool) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)

        delegate = self
        backgroundColor = .clear
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never
        decelerationRate = .fast
        bounces = true
        bouncesZoom = true
        delaysContentTouches = false
        maximumZoomScale = 6
        minimumZoomScale = 1

        imageView.contentMode = .scaleAspectFit
        imageView.clipsToBounds = true
        imageView.isUserInteractionEnabled = false
        addSubview(imageView)

        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        addGestureRecognizer(doubleTap)

        let singleTap = UITapGestureRecognizer(target: self, action: #selector(handleSingleTap(_:)))
        singleTap.numberOfTapsRequired = 1
        singleTap.require(toFail: doubleTap)
        addGestureRecognizer(singleTap)

        panGestureRecognizer.isEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func display(_ image: UIImage) {
        guard currentImage !== image else { return }
        currentImage = image
        imageView.image = image
        lastLaidOutSize = .zero
        setNeedsLayout()
    }

    func resetZoom(animated: Bool) {
        guard zoomScale > minimumZoomScale + 0.001 else { return }
        setZoomScale(minimumZoomScale, animated: animated)
        updateZoomState(force: true)
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        guard bounds.width > 0, bounds.height > 0 else { return }
        let size = bounds.size

        guard lastLaidOutSize != size else { return }
        lastLaidOutSize = size

        minimumZoomScale = 1
        maximumZoomScale = 6
        imageView.frame = CGRect(origin: .zero, size: size)
        contentSize = size

        if zoomScale != 1 {
            setZoomScale(1, animated: false)
        }
        contentOffset = .zero
        updateZoomState(force: true)
    }

    // MARK: - UIScrollViewDelegate

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        imageView
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        updateZoomState(force: false)
    }

    // MARK: - Gestures

    @objc private func handleSingleTap(_ gesture: UITapGestureRecognizer) {
        onSingleTap?()
    }

    @objc private func handleDoubleTap(_ gesture: UITapGestureRecognizer) {
        if zoomScale > minimumZoomScale + 0.001 {
            setZoomScale(minimumZoomScale, animated: true)
            updateZoomState(force: false)
            return
        }

        let targetScale = min(maximumZoomScale, max(2.8, minimumZoomScale * 2.8))
        let location = gesture.location(in: self)
        let zoomedWidth = bounds.width / targetScale
        let zoomedHeight = bounds.height / targetScale

        let zoomRect = CGRect(
            x: location.x - zoomedWidth / 2,
            y: location.y - zoomedHeight / 2,
            width: zoomedWidth,
            height: zoomedHeight
        )
        zoom(to: zoomRect, animated: true)
        updateZoomState(force: false)
    }

    private func updateZoomState(force: Bool) {
        let isZoomed = zoomScale > minimumZoomScale + 0.001
        panGestureRecognizer.isEnabled = isZoomed

        guard force || isZoomed != lastReportedZoomState else { return }
        lastReportedZoomState = isZoomed
        onZoomChanged?(isZoomed)
    }
}
