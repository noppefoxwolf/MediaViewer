import MediaViewer
import MediaViewerCore
import UIKit

internal final class AnchorViewController: UIViewController {
    var onDismiss: (() -> Void)?
    private weak var previewController: DismissalTrackingPreviewController?
    private var syncState = PresentationSyncState<UUID>()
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
        let identityIndex = items.firstIndex(where: { $0 === selectedItem })

        if let previewController {
            guard !previewController.isBeingDismissed else { return }
            let plan = syncState.planUpdate(
                itemIDs: itemIDs,
                selectedID: selectedItem.id,
                identityIndex: identityIndex
            )
            if plan.pagesChanged {
                previewController.previewPages = items
            }
            if plan.shouldUpdateIndex {
                previewController.currentPreviewItemIndex = plan.targetIndex
            }
            return
        }

        guard presentedViewController == nil else { return }

        let initialIndex = PresentationSyncState.resolveIndex(
            itemIDs: itemIDs,
            selectedID: selectedItem.id,
            identityIndex: identityIndex
        )
        let previewController = DismissalTrackingPreviewController()
        previewController.onDismiss = { [weak self, weak previewController] in
            guard let self, self.resetAppliedState(for: previewController) else { return }
            self.onDismiss?()
        }
        previewController.currentPreviewItemIndex = initialIndex
        previewController.previewPages = items
        self.previewController = previewController
        syncState.recordInitialPresentation(itemIDs: itemIDs, selectedID: selectedItem.id)

        present(previewController, animated: true)
    }

    private func dismissPreviewControllerIfNeeded() {
        guard let previewController, !previewController.isBeingDismissed else { return }
        previewController.onDismiss = nil
        previewController.dismiss(animated: true) { [weak self, weak previewController] in
            guard let self else { return }
            self.resetAppliedState(for: previewController)
            self.applyDesiredStateIfReady()
        }
    }

    @discardableResult
    private func resetAppliedState(for target: DismissalTrackingPreviewController?) -> Bool {
        guard let target, previewController === target else { return false }
        previewController = nil
        syncState.reset()
        return true
    }
}

private final class DismissalTrackingPreviewController: PreviewController {
    var onDismiss: (() -> Void)?

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)

        if isBeingDismissed || presentingViewController == nil {
            onDismiss?()
        }
    }
}
