import Observation
public import SwiftUI
import UIKit

public struct DismissMediaViewerAction: Sendable {
    private let action: @MainActor @Sendable () -> Void

    public init(_ action: @escaping @MainActor @Sendable () -> Void = {}) {
        self.action = action
    }

    @MainActor
    public func callAsFunction() {
        action()
    }
}

private struct DismissMediaViewerActionKey: EnvironmentKey {
    static let defaultValue = DismissMediaViewerAction()
}

public extension EnvironmentValues {
    var dismissMediaViewer: DismissMediaViewerAction {
        get { self[DismissMediaViewerActionKey.self] }
        set { self[DismissMediaViewerActionKey.self] = newValue }
    }
}

@Observable
@MainActor
internal final class BottomAttachmentModel {
    var attachmentID: AnySendableHashable? = nil
    var attachmentView: AnyView? = nil
    var itemAttachmentView: AnyView? = nil
    var isHidden: Bool = false
    var dismissAction = DismissMediaViewerAction()

    var hasVisibleAttachments: Bool {
        attachmentView != nil || itemAttachmentView != nil
    }

    func setAttachment(_ attachment: PreviewAttachment?) {
        if attachmentID == attachment?.id {
            return
        }
        attachmentID = attachment?.id
        attachmentView = attachment?.makeView()
    }

    func setItemAttachment(_ view: AnyView?, animated: Bool) {
        if animated {
            withAnimation(.easeInOut(duration: UINavigationController.hideShowBarDuration)) {
                itemAttachmentView = view
            }
        } else {
            itemAttachmentView = view
        }
    }

    func setHidden(_ hidden: Bool, animated: Bool) {
        if animated {
            withAnimation(.easeInOut(duration: UINavigationController.hideShowBarDuration)) {
                isHidden = hidden
            }
        } else {
            isHidden = hidden
        }
    }
}

internal struct PreviewRootView: View {
    let pageViewController: PageViewController
    let model: BottomAttachmentModel

    var body: some View {
        ZStack(alignment: .bottom) {
            PageViewControllerRepresentable(pageViewController: pageViewController)
                .ignoresSafeArea()

            BottomAttachmentOverlayView(model: model)
        }
    }
}

private struct PageViewControllerRepresentable: UIViewControllerRepresentable {
    let pageViewController: PageViewController

    func makeUIViewController(context: Context) -> PageViewController {
        pageViewController
    }

    func updateUIViewController(_ uiViewController: PageViewController, context: Context) {}
}

private struct BottomAttachmentOverlayView: View {
    let model: BottomAttachmentModel

    var body: some View {
        if model.hasVisibleAttachments {
            VStack(alignment: .leading, spacing: 8) {
                if let attachmentView = model.attachmentView {
                    attachmentView
                        .id(model.attachmentID)
                }

                if let itemAttachmentView = model.itemAttachmentView {
                    itemAttachmentView
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .background(alignment: .bottom) {
                LinearGradient(
                    colors: [.clear, .black.opacity(0.65)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .padding(.top, -32)
                .ignoresSafeArea(edges: .bottom)
                .allowsHitTesting(false)
            }
            .opacity(model.isHidden ? 0 : 1)
            .allowsHitTesting(!model.isHidden)
            .environment(\.dismissMediaViewer, model.dismissAction)
        }
    }
}
