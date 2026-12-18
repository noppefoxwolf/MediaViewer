import UIKit

final class PreviewItemViewController: UIViewController {
    let previewPage: PreviewPage
    let index: Int
    nonisolated(unsafe) var readyToPreviewTask: Task<Void, Never>? = nil

    init(_ previewPage: PreviewPage, index: Int) {
        self.previewPage = previewPage
        self.index = index
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit {
        readyToPreviewTask?.cancel()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.isUserInteractionEnabled = true
        view.backgroundColor = .clear

        let thumbnailVC = previewPage.makeThumbnailViewController()
        if let thumbnailVC {
            embed(thumbnailVC)
        }

        readyToPreviewTask = Task { [weak self, weak thumbnailVC] in
            guard let self else { return }
            let contentVC = await self.previewPage.makeViewController()
            guard !Task.isCancelled else { return }
            thumbnailVC?.digup()
            self.embed(contentVC)
        }
    }
}
