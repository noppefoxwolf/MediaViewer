public import UIKit

public final class ThumbnailViewController: UIViewController {
    let thumbnailImageView = UIImageView()
    private nonisolated(unsafe) var loadTask: Task<Void, Never>?

    public init(unfolding: @escaping @MainActor @Sendable () async -> UIImage?) {
        super.init(nibName: nil, bundle: nil)
        loadTask = Task { [weak self] in
            let image = await unfolding()
            guard !Task.isCancelled, let self else { return }
            self.thumbnailImageView.image = image
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        loadTask?.cancel()
    }

    public override func loadView() {
        view = thumbnailImageView
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        thumbnailImageView.contentMode = .scaleAspectFit
    }
}
