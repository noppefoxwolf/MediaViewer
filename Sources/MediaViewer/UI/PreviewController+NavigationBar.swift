import UIKit

extension PreviewController: NavigationBarUIDelegate {
    func dismissActionTriggered() {
        setChromeHidden(true, animated: true)
        dismiss(animated: true)
    }

    func presentActivityActionTriggered() {
        guard presentedViewController == nil,
              !isBeingDismissed,
              !isBeingPresented,
              previewPages.indices.contains(currentPreviewItemIndex) else {
            return
        }
        let page = previewPages[currentPreviewItemIndex]
        let configuration = page.makeActivityItemsConfiguration()
        guard let configuration else { return }
        let vc = UIActivityViewController(
            activityItemsConfiguration: configuration
        )
        vc.completionWithItemsHandler = { [weak self] _, _, _, _ in
            Task { @MainActor [weak self] in
                self?.becomeFirstResponder()
            }
        }
        if !internalNavigationController.isNavigationBarHidden,
           let sourceItem = internalNavigationController.activityBarButtonItem {
            vc.popoverPresentationController?.sourceItem = sourceItem
        } else if let popover = vc.popoverPresentationController {
            popover.sourceView = view
            popover.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
        }
        present(vc, animated: true)
    }
}
