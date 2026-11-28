#if DEBUG
import Foundation
import UIKit

/// Creates a disposable folder of good-looking sample pages for CI and local
/// UI testing. This is compiled only into Debug builds and is only activated by
/// the `-demo-reader` launch argument.
@MainActor
enum DemoFolderFactory {
    private struct PageSpec {
        let fileName: String
        let title: String
        let subtitle: String
        let topColor: UIColor
        let bottomColor: UIColor
        let accentColor: UIColor
    }

    static func createDemoFolder() throws -> URL {
        let fileManager = FileManager.default
        let folder = fileManager.temporaryDirectory
            .appendingPathComponent("PictureViewerDemo", isDirectory: true)

        try? fileManager.removeItem(at: folder)
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)

        let specs: [PageSpec] = [
            PageSpec(
                fileName: "01-Sunrise.png",
                title: "晨光",
                subtitle: "SUNRISE",
                topColor: UIColor(red: 0.10, green: 0.18, blue: 0.42, alpha: 1),
                bottomColor: UIColor(red: 0.92, green: 0.42, blue: 0.32, alpha: 1),
                accentColor: UIColor(red: 1.0, green: 0.80, blue: 0.48, alpha: 1)
            ),
            PageSpec(
                fileName: "02-Tides.png",
                title: "潮汐",
                subtitle: "TIDES",
                topColor: UIColor(red: 0.02, green: 0.20, blue: 0.28, alpha: 1),
                bottomColor: UIColor(red: 0.10, green: 0.48, blue: 0.58, alpha: 1),
                accentColor: UIColor(red: 0.56, green: 0.93, blue: 0.88, alpha: 1)
            ),
            PageSpec(
                fileName: "03-Valley.png",
                title: "山谷",
                subtitle: "VALLEY",
                topColor: UIColor(red: 0.16, green: 0.08, blue: 0.29, alpha: 1),
                bottomColor: UIColor(red: 0.37, green: 0.29, blue: 0.67, alpha: 1),
                accentColor: UIColor(red: 0.86, green: 0.78, blue: 1.0, alpha: 1)
            ),
            PageSpec(
                fileName: "04-Nightfall.png",
                title: "夜色",
                subtitle: "NIGHTFALL",
                topColor: UIColor(red: 0.01, green: 0.02, blue: 0.06, alpha: 1),
                bottomColor: UIColor(red: 0.08, green: 0.15, blue: 0.35, alpha: 1),
                accentColor: UIColor(red: 0.48, green: 0.70, blue: 1.0, alpha: 1)
            )
        ]

        for (index, spec) in specs.enumerated() {
            let image = render(spec: spec, pageIndex: index, pageCount: specs.count)
            guard let data = image.pngData() else {
                throw FolderScannerError.cannotEnumerate
            }
            try data.write(to: folder.appendingPathComponent(spec.fileName))
        }

        return folder
    }

    private static func render(spec: PageSpec, pageIndex: Int, pageCount: Int) -> UIImage {
        let size = CGSize(width: 1200, height: 1600)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true

        return UIGraphicsImageRenderer(size: size, format: format).image { rendererContext in
            let context = rendererContext.cgContext
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            let colors = [spec.topColor.cgColor, spec.bottomColor.cgColor] as CFArray
            if let gradient = CGGradient(
                colorsSpace: colorSpace,
                colors: colors,
                locations: [0, 1]
            ) {
                context.drawLinearGradient(
                    gradient,
                    start: .zero,
                    end: CGPoint(x: size.width, y: size.height),
                    options: []
                )
            }

            // Soft translucent circles for a poster-like feel.
            context.setFillColor(spec.accentColor.withAlphaComponent(0.10).cgColor)
            context.fillEllipse(in: CGRect(x: 640, y: -260, width: 900, height: 900))
            context.setFillColor(UIColor.white.withAlphaComponent(0.055).cgColor)
            context.fillEllipse(in: CGRect(x: -280, y: 940, width: 820, height: 820))

            context.setStrokeColor(UIColor.white.withAlphaComponent(0.13).cgColor)
            context.setLineWidth(1.5)
            context.stroke(CGRect(x: 68, y: 68, width: size.width - 136, height: size.height - 136))

            drawSmallCaps(
                "PICTURE VIEWER  ·  DEMO",
                at: CGPoint(x: 96, y: 118),
                color: UIColor.white.withAlphaComponent(0.58)
            )

            drawSmallCaps(
                String(format: "%02d / %02d", pageIndex + 1, pageCount),
                at: CGPoint(x: 920, y: 118),
                color: UIColor.white.withAlphaComponent(0.58)
            )

            drawText(
                spec.subtitle,
                at: CGPoint(x: 96, y: 720),
                font: .systemFont(ofSize: 30, weight: .semibold),
                color: spec.accentColor.withAlphaComponent(0.9),
                kern: 9
            )

            drawText(
                spec.title,
                at: CGPoint(x: 88, y: 790),
                font: .systemFont(ofSize: 230, weight: .bold),
                color: .white
            )

            drawText(
                "轻点画面隐藏工具栏，左右滑动翻页。",
                at: CGPoint(x: 96, y: 1170),
                font: .systemFont(ofSize: 38, weight: .regular),
                color: UIColor.white.withAlphaComponent(0.72)
            )

            // A thin accent rule and a page indicator at the bottom.
            context.setFillColor(spec.accentColor.withAlphaComponent(0.85).cgColor)
            context.fill(CGRect(x: 96, y: 1320, width: 160, height: 5))

            for index in 0..<pageCount {
                let isCurrent = index == pageIndex
                context.setFillColor(
                    (isCurrent ? spec.accentColor : UIColor.white.withAlphaComponent(0.25)).cgColor
                )
                context.fillEllipse(
                    in: CGRect(x: 96 + CGFloat(index) * 34, y: 1372, width: 18, height: 18)
                )
            }
        }
    }

    private static func drawSmallCaps(
        _ string: String,
        at point: CGPoint,
        color: UIColor
    ) {
        drawText(
            string,
            at: point,
            font: .systemFont(ofSize: 22, weight: .semibold),
            color: color,
            kern: 5
        )
    }

    private static func drawText(
        _ string: String,
        at point: CGPoint,
        font: UIFont,
        color: UIColor,
        kern: CGFloat = 0
    ) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .kern: kern
        ]
        (string as NSString).draw(at: point, withAttributes: attributes)
    }
}
#endif
