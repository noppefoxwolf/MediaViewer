import MediaViewer
import SwiftUI
import UIKit

public extension View {
    func mediaViewer(
        item: Binding<PreviewPage?>,
        items: [PreviewPage],
    ) -> some View {
        modifier(
            MediaViewerModifier(
                item: item,
                items: items,
            )
        )
    }
}

private struct MediaViewerModifier: ViewModifier {
    @Binding var item: PreviewPage?
    let items: [PreviewPage]

    func body(content: Content) -> some View {
        content.background {
            MediaViewerPresentationAnchor(
                item: $item,
                items: items,
            )
            .frame(width: 0, height: 0)
        }
    }
}

private struct MediaViewerPresentationAnchor: UIViewControllerRepresentable {
    @Binding var item: PreviewPage?
    let items: [PreviewPage]

    func makeUIViewController(context: Context) -> MediaViewerAnchorViewController {
        let viewController = MediaViewerAnchorViewController()
        viewController.onDismiss = {
            item = nil
        }
        return viewController
    }

    func updateUIViewController(
        _ viewController: MediaViewerAnchorViewController,
        context: Context
    ) {
        viewController.update(
            items: items,
            selectedItem: item
        )
    }

    static func dismantleUIViewController(
        _ uiViewController: MediaViewerAnchorViewController,
        coordinator: ()
    ) {
        uiViewController.dismissForDismantle()
    }
}

private final class MediaViewerAnchorViewController: UIViewController {
    var onDismiss: (() -> Void)?
    private weak var previewController: MediaViewerPresentationController?
    private var appliedItemIDs: [UUID] = []
    private var appliedSelectedItemID: UUID?
    private var desiredState: (items: [PreviewPage], selectedItem: PreviewPage?)?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        applyDesiredStateIfReady()
    }

    func update(
        items: [PreviewPage],
        selectedItem: PreviewPage?
    ) {
        desiredState = (items, selectedItem)
        applyDesiredStateIfReady()
    }

    func dismissForDismantle() {
        desiredState = nil
        dismissPreviewControllerIfNeeded()
    }

    private func applyDesiredStateIfReady() {
        guard isViewLoaded, let desiredState else { return }

        if let selectedItem = desiredState.selectedItem {
            guard view.window != nil else { return }
            presentPreviewControllerIfNeeded(
                items: desiredState.items,
                selectedItem: selectedItem
            )
        } else {
            dismissPreviewControllerIfNeeded()
        }
    }

    private func presentPreviewControllerIfNeeded(
        items: [PreviewPage],
        selectedItem: PreviewPage
    ) {
        let itemIDs = items.map(\.id)
        let currentPreviewItemIndex = items.firstIndex(where: { $0 === selectedItem })
            ?? items.firstIndex(where: { $0.id == selectedItem.id })
            ?? 0

        if let previewController {
            guard !previewController.isBeingDismissed else { return }
            let pagesChanged = itemIDs != appliedItemIDs
            let selectionChanged = selectedItem.id != appliedSelectedItemID

            if pagesChanged {
                previewController.previewPages = items
                appliedItemIDs = itemIDs
            }
            if pagesChanged || selectionChanged {
                previewController.currentPreviewItemIndex = currentPreviewItemIndex
                appliedSelectedItemID = selectedItem.id
            }
            return
        }

        guard presentedViewController == nil else { return }

        let previewController = MediaViewerPresentationController()
        previewController.onDismiss = { [weak self, weak previewController] in
            guard let self, self.previewController === previewController else { return }
            self.previewController = nil
            self.appliedItemIDs = []
            self.appliedSelectedItemID = nil
            self.onDismiss?()
        }
        previewController.currentPreviewItemIndex = currentPreviewItemIndex
        previewController.previewPages = items
        self.previewController = previewController
        self.appliedItemIDs = itemIDs
        self.appliedSelectedItemID = selectedItem.id

        present(previewController, animated: true)
    }

    private func dismissPreviewControllerIfNeeded() {
        guard let previewController, !previewController.isBeingDismissed else { return }
        previewController.onDismiss = nil
        previewController.dismiss(animated: true) { [weak self, weak previewController] in
            guard let self else { return }
            if self.previewController === previewController {
                self.previewController = nil
                self.appliedItemIDs = []
                self.appliedSelectedItemID = nil
            }
            self.applyDesiredStateIfReady()
        }
    }
}

private final class MediaViewerPresentationController: PreviewController {
    var onDismiss: (() -> Void)?

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)

        if isBeingDismissed || presentingViewController == nil {
            onDismiss?()
        }
    }
}
