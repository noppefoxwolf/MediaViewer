import MediaViewer
public import UIKit
public import AVKit
import os
import Combine

public final class PlayerPreviewItemViewController: UIViewController {
    let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "MediaViewer",
        category: #file
    )

    private let playerView = AVPlayerView()
    private let contentUnavailableView = UIContentUnavailableView(configuration: .empty())

    let player: AVPlayer
    var cancellables: Set<AnyCancellable> = []
    private var errorObserver: AnyCancellable?
    private var shouldResumeOnAppear = true

    public init(player: AVPlayer) {
        self.player = player
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    public override func loadView() {
        view = playerView
        view.addSubview(contentUnavailableView)
        contentUnavailableView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate(
            [
                contentUnavailableView.topAnchor.constraint(
                    equalTo: view.topAnchor
                ),
                contentUnavailableView.leadingAnchor.constraint(
                    equalTo: view.leadingAnchor
                ),
                contentUnavailableView.trailingAnchor.constraint(
                    equalTo: view.trailingAnchor
                ),
                contentUnavailableView.bottomAnchor.constraint(
                    equalTo: view.bottomAnchor
                ),
            ]
        )
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        playerView.playerLayer.player = player

        player.publisher(for: \.currentItem)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] item in
                self?.observeError(for: item)
            }
            .store(in: &cancellables)
    }

    private func observeError(for item: AVPlayerItem?) {
        errorObserver = nil
        contentUnavailableView.configuration = UIContentUnavailableConfiguration.empty()
        guard let item else { return }
        errorObserver = item
            .publisher(for: \.error)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] error in
                var configuration = UIContentUnavailableConfiguration.empty()
                if let error {
                    configuration.secondaryText = error.localizedDescription
                }
                self?.contentUnavailableView.configuration = configuration
            }
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        logger.debug("\(#function)")
        if shouldResumeOnAppear {
            if let item = player.currentItem,
               item.duration.isNumeric,
               item.duration.seconds > 0,
               player.currentTime().seconds >= item.duration.seconds - 0.1 {
                player.seek(to: .zero)
            }
            player.play()
        }
        mediaPreviewController?.setItemAttachment(owner: self) {
            SeekbarView(player: player)
        }
    }

    public override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        logger.debug("\(#function)")
        shouldResumeOnAppear = player.rate != 0
        player.pause()
        mediaPreviewController?.clearItemAttachment(owner: self)
    }
}

fileprivate final class AVPlayerView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}
