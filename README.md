# 图片阅读器 · PictureViewer

一个用 SwiftUI 写的 iOS 本地图片阅读器：从“文件”里选择一个文件夹，然后全屏翻页浏览里面的所有图片。

- 最低系统版本：**iOS 26**
- 构建工具链：**Xcode 26**
- CI：GitHub Actions 的 `macos-26` runner，每次推送自动编译、启动模拟器、跑 UI 测试并截图

| 首页 | 全屏阅读器 |
| --- | --- |
| ![首页](docs/home-screen.png) | ![阅读器](docs/reader-screen.png) |

## 功能

- 通过系统“文件”App 打开任意文件夹（支持 iCloud Drive、On My iPhone、第三方文件提供商）
- 递归扫描子文件夹，按文件名自然排序（`1.jpg`、`2.jpg`、`10.jpg`）
- 横向翻页，支持按钮和手势
- 双指缩放、双击放大/还原、放大后拖动
- 轻点画面显示/隐藏工具栏
- 缩略图网格快速跳页
- 记住最近打开的文件夹（security-scoped bookmark），下次直接点开
- 图片在后台线程按屏幕尺寸降采样，使用内存缓存并预加载相邻页
- 支持 JPG、PNG、HEIC/HEIF、GIF（首帧）、WebP、TIFF、BMP 等 ImageIO 可解码格式
- 纯本地读取，无网络请求，不上传图片

## 在 Xcode 中运行

1. 用 Xcode 26 打开 `PictureViewer.xcodeproj`。
2. 选择 `PictureViewer` scheme，以及一台 iOS 26 真机或模拟器。
3. 真机运行时，在 **Signing & Capabilities** 里选择自己的 Team，并把 Bundle Identifier 改成一个唯一值。
4. 运行后点“打开文件夹”，在系统文件选择器里选择图片文件夹。

> 模拟器上的“文件”App 默认没有图片。可以先把图片拖进模拟器（会保存到“照片”），但它们不是文件夹；也可以把测试文件夹复制到模拟器的 iCloud Drive / On My iPhone 目录，或用真机测试文件夹选择。

## 构建（GitHub Actions）

工作流位于 [`.github/workflows/build.yml`](.github/workflows/build.yml)：

- runner：`macos-26`
- 强制检查 `xcodebuild` 版本为 Xcode 26
- 编译 iOS Simulator 版本
- 启动 iOS 26 模拟器，安装并打开 App，截取首页
- 用 `-demo-reader` 启动内置的 Debug 示例图片，截取阅读器页面
- 运行 XCUITest：按钮翻页、滑动翻页、打开缩略图墙、关闭返回首页
- 额外构建一个无签名的 `PictureViewer-unsigned.ipa`（Release / arm64 真机）
- 上传 `PictureViewer-simulator.zip`、`PictureViewer-unsigned.ipa`、两张截图、构建日志和测试日志到 Actions artifacts

下载 simulator 版 App 后可以拖进 iOS Simulator（或解压后 `xcrun simctl install`）。`PictureViewer-unsigned.ipa` 可以用 Sideloadly、AltStore 等工具用自己的 Apple ID / 证书签名后装到真机；未签名的 IPA 不能直接安装。

> `-demo-reader` 是 `#if DEBUG` 的测试入口，只会在 Debug 构建中生成一个临时示例文件夹，不会出现在 Release 包中。

本地也可以用同样的命令构建：

```bash
xcodebuild \
  -project PictureViewer.xcodeproj \
  -scheme PictureViewer \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## 使用方式

| 操作 | 效果 |
| --- | --- |
| 左右滑动 | 上一张 / 下一张 |
| 轻点画面 | 显示 / 隐藏工具栏 |
| 双指捏合 | 缩放 |
| 双击 | 在 1x 和 2.8x 之间切换 |
| 放大后拖动 | 查看图片细节 |
| 右上角网格按钮 | 打开缩略图墙跳页 |
| 左上角 × | 关闭阅读器，回到首页 |

## 目录结构

```
PictureViewer/
├── App/                 # App 入口
├── Models/              # ImageItem
├── Services/            # 文件夹扫描、图片解码缓存、状态管理
├── Views/               # 首页、阅读器、缩略图墙、缩放图片视图
└── Resources/           # Assets、App Icon
PictureViewerUITests/     # XCUITest
PictureViewer.xcodeproj/
docs/                     # README 截图
Scripts/ci_pick_simulator.py
.github/workflows/build.yml
Tools/make_icon.py
```

## 已知限制

- 动图（GIF/WebP）当前只显示第一帧。
- 首次扫描超大文件夹需要几秒；扫描期间会显示进度浮层。
- 旋转屏幕后分页停留在当前页，但 SwiftUI 分页视图可能需要轻微滑动重新对齐（后续版本会处理）。
- 缩略图墙使用 600 px 降采样缩略图；如果图片数量达到数万张，首次打开缩略图墙会有加载耗时。
