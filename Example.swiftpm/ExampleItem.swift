import AVFoundation
import MediaViewer
import MediaViewerBuiltins
import MediaViewerSwiftUI
import SwiftUI
import UIKit

enum ExampleItem: Hashable, Identifiable {
    case image(UIImage, title: String, subtitle: String, sharedGroup: Bool)
    case video(URL, title: String, subtitle: String)
    case asyncText(String)
    case customControls
    case failed

    var id: String {
        switch self {
        case .image(_, let title, _, let sharedGroup):
            "image-\(title)-\(sharedGroup)"
        case .video(_, let title, _):
            "video-\(title)"
        case .asyncText(let text):
            "async-\(text)"
        case .customControls:
            "custom-controls"
        case .failed:
            "failed"
        }
    }

    var title: String {
        switch self {
        case .image(_, let title, _, _):
            title
        case .video(_, let title, _):
            title
        case .asyncText:
            "Async Load"
        case .customControls:
            "Custom Controls"
        case .failed:
            "Failed Video"
        }
    }

    var subtitle: String {
        switch self {
        case .image(_, _, let subtitle, _):
            subtitle
        case .video(_, _, let subtitle):
            subtitle
        case .asyncText:
            "Thumbnail + UIKit Attachment"
        case .customControls:
            "Item Attachment Views"
        case .failed:
            "Error State"
        }
    }

    var mediaPage: PreviewPage {
        switch self {
        case .image(let image, _, _, let sharedGroup):
            PreviewPage(
                image: image,
                attachment: sharedGroup ? Self.sharedMediaAttachment : nil
            )
        case .video(let url, _, _):
            PreviewPage(
                player: AVPlayer(url: url),
                attachment: Self.sharedMediaAttachment
            )
        case .asyncText(let text):
            PreviewPage(
                viewControllerProvider: {
                    try? await Task.sleep(for: .seconds(1))
                    let vc = UIHostingController(
                        rootView: VStack(spacing: 12) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 48))
                            Text(text)
                                .font(.title.bold())
                        }
                        .foregroundStyle(.white)
                    )
                    vc.view.backgroundColor = .clear
                    return vc
                },
                thumbnailViewControllerProvider: {
                    let vc = UIHostingController(rootView: ProgressView().tint(.white))
                    vc.view.backgroundColor = .clear
                    return vc
                },
                activityProvider: {
                    UIActivityItemsConfiguration(objects: [text as NSString])
                },
                attachment: PreviewAttachment(id: "uikit-attachment") {
                    UIKitCaptionViewController(
                        title: "UIKit Attachment",
                        body: "Loaded asynchronously with a thumbnail and shareable text activity."
                    )
                }
            )
        case .customControls:
            PreviewPage(
                viewControllerProvider: {
                    CustomControlsItemViewController()
                },
                attachment: Self.makeSwiftUICaptionAttachment(
                    id: "custom-controls",
                    title: "Custom Item Controls",
                    body: "This item injects its own bottom control bar via setItemAttachmentViews(_:animated:)."
                )
            )
        case .failed:
            PreviewPage(
                player: AVPlayer(url: URL(string: "https://example.com")!),
                attachment: Self.makeSwiftUICaptionAttachment(
                    id: "failed",
                    title: "Failed Video",
                    body: "Demonstrates AVPlayer error presentation alongside an attachment."
                )
            )
        }
    }

    private static let sharedMediaAttachment = makeSwiftUICaptionAttachment(
        id: "shared-media-group",
        title: "Shared Media Group (1–3)",
        body: "Photo 1, Photo 2, and Sample Video share this attachment by ID without remounting."
    )

    private static func makeSwiftUICaptionAttachment(id: String, title: String, body: String) -> PreviewAttachment {
        PreviewAttachment(id: id) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(body)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.colorScheme, .dark)
        }
    }

    static let samples: [ExampleItem] = [
        .image(UIImage(resource: .image1), title: "Photo 1", subtitle: "Shared Group (1/3)", sharedGroup: true),
        .image(UIImage(resource: .image2), title: "Photo 2", subtitle: "Shared Group (2/3)", sharedGroup: true),
        .video(
            URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/adv_dv_atmos/main.m3u8")!,
            title: "Sample Video",
            subtitle: "Shared Group + Seekbar (3/3)"
        ),
        .asyncText("Hello, MediaViewer!"),
        .customControls,
        .image(UIImage(resource: .image1), title: "Plain Photo", subtitle: "No Attachment", sharedGroup: false),
        .failed,
    ]
}

private final class UIKitCaptionViewController: UIViewController {
    private let titleText: String
    private let bodyText: String

    init(title: String, body: String) {
        self.titleText = title
        self.bodyText = body
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        let titleLabel = UILabel()
        titleLabel.text = titleText
        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.textColor = .white

        let bodyLabel = UILabel()
        bodyLabel.text = bodyText
        bodyLabel.font = .preferredFont(forTextStyle: .subheadline)
        bodyLabel.textColor = .secondaryLabel
        bodyLabel.overrideUserInterfaceStyle = .dark
        bodyLabel.numberOfLines = 0

        let stackView = UIStackView(arrangedSubviews: [titleLabel, bodyLabel])
        stackView.axis = .vertical
        stackView.spacing = 4
        stackView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stackView)

        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: view.topAnchor),
            view.bottomAnchor.constraint(equalTo: stackView.bottomAnchor),
            stackView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: stackView.trailingAnchor),
        ])
    }
}

private final class CustomControlsItemViewController: UIViewController {
    private var count = 0
    private let countLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        countLabel.font = .monospacedDigitSystemFont(ofSize: 48, weight: .bold)
        countLabel.textColor = .white
        countLabel.textAlignment = .center
        countLabel.translatesAutoresizingMaskIntoConstraints = false
        updateCountLabel()

        view.addSubview(countLabel)
        NSLayoutConstraint.activate([
            countLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            countLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        mediaPreviewController?.setItemAttachmentViews([makeControlBar()])
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        mediaPreviewController?.setItemAttachmentViews([])
    }

    private func updateCountLabel() {
        countLabel.text = "Count: \(count)"
    }

    private func makeControlBar() -> UIView {
        var minusConfig = UIButton.Configuration.tinted()
        minusConfig.image = UIImage(systemName: "minus")
        minusConfig.baseForegroundColor = .white
        let minusButton = UIButton(configuration: minusConfig, primaryAction: UIAction { [weak self] _ in
            self?.count -= 1
            self?.updateCountLabel()
        })

        var plusConfig = UIButton.Configuration.tinted()
        plusConfig.image = UIImage(systemName: "plus")
        plusConfig.baseForegroundColor = .white
        let plusButton = UIButton(configuration: plusConfig, primaryAction: UIAction { [weak self] _ in
            self?.count += 1
            self?.updateCountLabel()
        })

        let stackView = UIStackView(arrangedSubviews: [minusButton, plusButton])
        stackView.axis = .horizontal
        stackView.spacing = 12
        stackView.distribution = .fillEqually
        return stackView
    }
}
