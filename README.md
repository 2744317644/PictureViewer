# 图片阅读器 · PictureViewer

一个用 SwiftUI 写的 iOS 本地图片阅读器：把常用的图片文件夹加入“我的文件夹”，然后全屏翻页浏览里面的所有图片。

- 最低系统版本：**iOS 26**
- 构建工具链：**Xcode 26**
- CI：GitHub Actions 的 `macos-26` runner，每次推送自动编译、启动模拟器、跑 UI 测试并截图

| 我的文件夹 | 全屏阅读器 |
| --- | --- |
| ![我的文件夹](docs/library-screen.png) | ![阅读器](docs/reader-screen.png) |

## 功能

- 文件管理器式首页：以卡片展示已加入的文件夹、封面、图片数量和最近打开时间
- 使用原生 `UIDocumentPickerViewController(asCopy: false)` 选择文件夹，修复 SwiftUI `fileImporter` 在 iOS 26 上无法选中文件夹的问题
- 支持添加多个文件夹、通过卡片菜单移除；文件夹顺序按最近打开排列
- 使用 security-scoped bookmark 持久化文件夹访问权限，重启 App 后仍可直接打开
- 递归扫描子文件夹，按文件名自然排序（`1.jpg`、`2.jpg`、`10.jpg`）
- 横向翻页，支持按钮和手势
- 双指缩放、双击放大/还原、放大后拖动
- 轻点画面显示/隐藏工具栏
- 缩略图网格快速跳页
- 文件夹封面从第一张图片自动生成并缓存
- 图片在后台线程按屏幕尺寸降采样，使用内存缓存并预加载相邻页
- 支持 JPG、PNG、HEIC/HEIF、GIF（首帧）、WebP、TIFF、BMP 等 ImageIO 可解码格式
- 纯本地读取，无网络请求，不上传图片

## 在 Xcode 中运行

1. 用 Xcode 26 打开 `PictureViewer.xcodeproj`。
2. 选择 `PictureViewer` scheme，以及一台 iOS 26 真机或模拟器。
3. 真机运行时，在 **Signing & Capabilities** 里选择自己的 Team，并把 Bundle Identifier 改成一个唯一值。
4. 运行后点“添加文件夹”或“选择文件夹”，在系统“文件”里进入目标文件夹，再点右上角“打开”。
5. 返回首页后点文件夹卡片，开始全屏阅读。

> 模拟器上的“文件”App 默认没有图片。可以先把测试文件夹复制到模拟器的 iCloud Drive / On My iPhone 目录，或用真机测试文件夹选择。

## 构建（GitHub Actions）

工作流位于 [`.github/workflows/build.yml`](.github/workflows/build.yml)：

- runner：`macos-26`
- 强制检查 `xcodebuild` 版本为 Xcode 26
- 编译 iOS Simulator 版本
- 启动 iOS 26 模拟器，安装并打开 App，截取空首页
- 用 `-demo-library` 添加内置示例文件夹，截取“我的文件夹”
- 用 `-demo-reader` 启动内置示例图片，截取阅读器页面
- 运行 XCUITest：文件夹库打开、按钮翻页、滑动翻页、打开缩略图墙、关闭返回首页
- 额外构建一个无签名的 `PictureViewer-unsigned.ipa`（Release / arm64 真机）
- 上传 `PictureViewer-simulator.zip`、`PictureViewer-unsigned.ipa`、三张截图、构建日志和测试日志到 Actions artifacts

下载 simulator 版 App 后可以拖进 iOS Simulator（或解压后 `xcrun simctl install`）。`PictureViewer-unsigned.ipa` 可以用 Sideloadly、AltStore 等工具用自己的 Apple ID / 证书签名后装到真机；未签名的 IPA 不能直接安装。

> `-demo-reader` / `-demo-library` 是 `#if DEBUG` 的测试入口，只会在 Debug 构建中生成临时示例文件夹，不会出现在 Release 包中。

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
| 首页右上角 + / “添加文件夹” | 从“文件”里选择一个图片文件夹加入列表 |
| 点击文件夹卡片 | 打开该文件夹并开始阅读 |
| 文件夹卡片右上角 ⋯ | 打开或从列表中移除 |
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
- 文件夹封面保存在 Caches 中，系统清理缓存后会暂时显示文件夹图标，下次打开该文件夹时自动重新生成。
- 首次扫描超大文件夹需要几秒；扫描期间会显示进度浮层。
- 系统文件选择器的操作未在 CI 中自动点击，真机上的权限路径需要实际选择一次文件夹验证。
- 旋转屏幕后分页停留在当前页，但 SwiftUI 分页视图可能需要轻微滑动重新对齐（后续版本会处理）。
- 缩略图墙使用 600 px 降采样缩略图；如果图片数量达到数万张，首次打开缩略图墙会有加载耗时。
