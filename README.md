# MediaViewer

![](https://github.com/noppefoxwolf/MediaViewer/blob/main/.github/example.gif)

A modern, lightweight media viewer for iOS and visionOS with built-in support for images, videos, custom content, SwiftUI integration, and bottom attachments.

## Features

- **Zero Dependencies** - Pure UIKit core with optional Builtins and SwiftUI modules
- **Multi-Media Support** - Zoomable images, `AVPlayer` videos with seekbar, and any custom `UIViewController`
- **Smooth Transitions** - Morphing presentation and interactive vertical pan-to-dismiss
- **Async Loading** - Display thumbnails immediately while full content loads asynchronously
- **Bottom Attachments** - Attach captions or custom views with automatic gradient backdrop, shareable across page groups by `id`
- **SwiftUI Support** - Present with `.mediaViewer(item:items:)` and build attachments directly from SwiftUI views
- **Keyboard Navigation** - Left/right arrow key paging and Escape-to-dismiss support
- **Swift 6 Ready** - Full strict concurrency support

## Modules

| Product | Description |
| --- | --- |
| `MediaViewer` | Core viewer (`PreviewController`, `PreviewPage`, `PreviewAttachment`, transitions) |
| `MediaViewerBuiltins` | Built-in image/video viewers, `Seekbar`, and `PreviewPage` convenience initializers |
| `MediaViewerSwiftUI` | SwiftUI `.mediaViewer(item:items:)` presentation modifier |

## Installation

### Swift Package Manager

```swift
dependencies: [
    .package(url: "https://github.com/noppefoxwolf/MediaViewer", from: "0.3.0")
],
targets: [
    .target(
        name: "YourTarget",
        dependencies: [
            "MediaViewer",
            "MediaViewerBuiltins", // Optional: image & video convenience initializers
            "MediaViewerSwiftUI",  // Optional: SwiftUI .mediaViewer(item:items:) modifier
        ]
    )
]
```

## Quick Start

### UIKit

```swift
import AVFoundation
import MediaViewer
import MediaViewerBuiltins
import SwiftUI

let pages = [
    PreviewPage(image: UIImage(named: "photo")!),
    PreviewPage(player: AVPlayer(url: videoURL)),
    PreviewPage(viewControllerProvider: {
        UIHostingController(rootView: Text("Custom Content"))
    })
]

let previewController = PreviewController()
previewController.delegate = self
previewController.previewPages = pages
previewController.currentPreviewItemIndex = 0
present(previewController, animated: true)
```

### SwiftUI

```swift
import MediaViewer
import MediaViewerBuiltins
import MediaViewerSwiftUI
import SwiftUI

struct ContentView: View {
    @State private var selectedItem: PreviewPage?
    let pages: [PreviewPage]

    var body: some View {
        Button("Open Viewer") {
            selectedItem = pages.first
        }
        .mediaViewer(item: $selectedItem, items: pages)
    }
}
```

## Attachments

Use `PreviewAttachment` to display captions or custom UI at the bottom of the viewer.
Pages sharing the same attachment `id` reuse the same attachment view without remounting when swiping between them. For video items, the built-in seekbar stacks automatically below the attachment.

```swift
import MediaViewer
import MediaViewerBuiltins
import SwiftUI

let sharedAttachment = PreviewAttachment(id: "post-1") {
    VStack(alignment: .leading, spacing: 4) {
        Text("Post Title").font(.headline)
        Text("Caption shared across items 1–3.").font(.subheadline)
    }
    .foregroundStyle(.white)
    .frame(maxWidth: .infinity, alignment: .leading)
}

let pages = [
    PreviewPage(image: image1, attachment: sharedAttachment),
    PreviewPage(image: image2, attachment: sharedAttachment),
    PreviewPage(player: player, attachment: sharedAttachment), // Shows caption + seekbar
]
```

Attachment views can dismiss the viewer using `@Environment(\.dismissMediaViewer)`.

Custom item view controllers can also provide item-specific bottom controls (like `SeekbarView`) via `mediaPreviewController?.setItemAttachment(owner: self) { ... }` and remove them with `clearItemAttachment(owner: self)` (passing `owner: self` prevents an outgoing page from clearing an adjacent page's controls during swipe transitions).

## API Reference

### `PreviewPage`

Represents a single page in the viewer. Conforms to `Sendable` and `Identifiable`.

#### Convenience Initializers (`MediaViewerBuiltins`)

```swift
let imagePage = PreviewPage(image: image, attachment: attachment)
let videoPage = PreviewPage(player: player, attachment: attachment)
```

#### Custom Content

```swift
let customPage = PreviewPage(
    id: UUID(),
    viewControllerProvider: {
        try? await Task.sleep(for: .seconds(1))
        return UIHostingController(rootView: YourCustomView())
    },
    thumbnailViewControllerProvider: {
        UIHostingController(rootView: ProgressView())
    },
    activityProvider: {
        UIActivityItemsConfiguration(objects: ["Share this content"])
    },
    attachment: attachment
)
```

### `PreviewController`

Displays `PreviewPage` items with paging, bar hiding on tap, interactive dismiss, and bottom attachments.

- `previewPages: [PreviewPage]` - Pages to display
- `currentPreviewItemIndex: Int` - Currently visible page index
- `currentPreviewItem: PreviewPage?` - Currently visible page
- `delegate: (any PreviewControllerDelegate)?` - Delegate for morphing transitions
- `setItemAttachment(owner: AnyObject? = nil, animated: Bool = true, @ViewBuilder content: () -> Content)` - Sets item-specific bottom controls (such as a video seekbar)
- `clearItemAttachment(owner: AnyObject? = nil, animated: Bool = true)` - Clears item-specific bottom controls (scoped to `owner` when provided)

### `PreviewControllerDelegate`

Return the source view to animate from when presenting the viewer:

```swift
extension YourViewController: PreviewControllerDelegate {
    func previewController(_ controller: PreviewController, transitionViewFor page: PreviewPage) -> UIView? {
        guard let indexPath = collectionView.indexPathsForSelectedItems?.first else { return nil }
        return collectionView.cellForItem(at: indexPath)
    }
}
```

## Requirements

- iOS 17.0+ / visionOS 2.0+
- Swift 6.4+

## Development

MediaViewer targets iOS and visionOS, so build with an iOS destination instead of plain `swift build`:

```sh
xcodebuild build-for-testing -scheme MediaViewer-Package -destination 'generic/platform=iOS Simulator'
```

To build the example app:

```sh
xcodebuild -scheme Example -destination 'generic/platform=iOS Simulator' build
```

## Apps Using MediaViewer

<p float="left">
    <a href="https://apps.apple.com/app/id1668645019"><img src="https://github.com/noppefoxwolf/markdown-resources/blob/main/app-icons/dev.noppe.snowfox.png" height="65"></a>
</p>

If your app uses MediaViewer, please add it via Pull Request!

## License

MIT License. See [LICENSE](LICENSE) for details.
