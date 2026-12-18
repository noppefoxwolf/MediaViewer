import UIKit
import AVKit
import MediaViewer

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
            thumbnailViewControllerProvider: {
                ThumbnailViewController(unfolding: { image })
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
        self.init(
            id: id,
            viewControllerProvider: {
                PlayerPreviewItemViewController(player: player)
            },
            thumbnailViewControllerProvider: { [weak player] in
                ThumbnailViewController { [weak player] in
                    await player?.currentItem?.asset.makeThumbnailImage()
                }
            },
            attachment: attachment
        )
    }
}
