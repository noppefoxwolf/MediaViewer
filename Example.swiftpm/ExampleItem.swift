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
            "Thumbnail + Share + Dismiss"
        case .customControls:
            "Item Attachment"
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
                attachment: PreviewAttachment(id: "async-attachment") {
                    AsyncAttachmentView()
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
                    body: "This item injects its own bottom control bar via setItemAttachment."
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
        body: "Photo 1, Photo 2, and Sample Video share this attachment by ID without remounting. Tap this caption to expand and collapse longer text, and swipe across items 1–3 to see the expanded state preserved."
    )

    private static func makeSwiftUICaptionAttachment(id: String, title: String, body: String) -> PreviewAttachment {
        PreviewAttachment(id: id) {
            ExpandableCaptionView(title: title, bodyText: body)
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

private struct ExpandableCaptionView: View {
    let title: String
    let bodyText: String
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.headline)
            Text(bodyText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(isExpanded ? nil : 2)
                .fixedSize(horizontal: false, vertical: true)
            Text(isExpanded ? "Show less" : "Show more")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.85))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.2)) {
                isExpanded.toggle()
            }
        }
        .environment(\.colorScheme, .dark)
    }
}

private struct AsyncAttachmentView: View {
    @Environment(\.dismissMediaViewer) private var dismissMediaViewer

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Async Attachment")
                    .font(.headline)
                Text("Loaded asynchronously with a thumbnail, shareable text, and dismiss action.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button("Close") {
                dismissMediaViewer()
            }
            .buttonStyle(.borderedProminent)
            .tint(.white.opacity(0.2))
        }
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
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
        mediaPreviewController?.setItemAttachment(owner: self) { [weak self] in
            HStack(spacing: 12) {
                Button {
                    self?.count -= 1
                    self?.updateCountLabel()
                } label: {
                    Image(systemName: "minus")
                        .frame(maxWidth: .infinity, minHeight: 24)
                }
                .buttonStyle(.bordered)
                .tint(.white)

                Button {
                    self?.count += 1
                    self?.updateCountLabel()
                } label: {
                    Image(systemName: "plus")
                        .frame(maxWidth: .infinity, minHeight: 24)
                }
                .buttonStyle(.bordered)
                .tint(.white)
            }
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        mediaPreviewController?.clearItemAttachment(owner: self)
    }

    private func updateCountLabel() {
        countLabel.text = "Count: \(count)"
    }
}
