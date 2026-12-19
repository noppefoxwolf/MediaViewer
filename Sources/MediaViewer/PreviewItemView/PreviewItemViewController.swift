import UIKit

final class PreviewItemViewController: UIViewController {
    let previewPage: PreviewPage
    let index: Int
    private nonisolated(unsafe) var readyToPreviewTask: Task<Void, Never>? = nil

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

        let previewPage = self.previewPage
        readyToPreviewTask = Task { [weak self, weak thumbnailVC] in
            let contentVC = await previewPage.makeViewController()
            guard let self, !Task.isCancelled else { return }
            thumbnailVC?.digup()
            self.embed(contentVC)
            self.mediaPreviewController?.registerDoubleTapFailureRequirements(in: contentVC.view)
        }
    }

    override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent)
        if parent != nil, isViewLoaded {
            mediaPreviewController?.registerDoubleTapFailureRequirements(in: view)
        }
    }
}
