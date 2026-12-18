public import UIKit
public import AVKit
public import MediaViewer

private struct UncheckedSendableBox<Value>: @unchecked Sendable {
    let value: Value
}

private struct WeakUncheckedSendableBox<Value: AnyObject>: @unchecked Sendable {
    weak var value: Value?
}

// Convenience initializers using MediaViewerBuiltins components
extension PreviewPage {
    public convenience init(
        id: UUID = UUID(),
        image: UIImage,
        attachment: PreviewAttachment? = nil
    ) {
        self.init(
            id: id,
            viewControllerProvider: {
                ImagePreviewItemViewController(image: image)
            },
            activityProvider: {
                let configuration = UIActivityItemsConfiguration(objects: [image])
                configuration.previewProvider = { (_, _, _) in
                    NSItemProvider(object: image)
                }
                return configuration
            },
            attachment: attachment
        )
    }

    public convenience init(
        id: UUID = UUID(),
        player: AVPlayer,
        attachment: PreviewAttachment? = nil
    ) {
        let playerBox = UncheckedSendableBox(value: player)
        let weakPlayerBox = WeakUncheckedSendableBox(value: player)
        self.init(
            id: id,
            viewControllerProvider: {
                PlayerPreviewItemViewController(player: playerBox.value)
            },
            thumbnailViewControllerProvider: {
                ThumbnailViewController {
                    await weakPlayerBox.value?.currentItem?.asset.makeThumbnailImage()
                }
            },
            attachment: attachment
        )
    }
}
