import MediaViewer
import SwiftUI
import UIKit

internal struct PresentationAnchor: UIViewControllerRepresentable {
    @Binding var item: PreviewPage?
    let items: [PreviewPage]

    func makeUIViewController(context: Context) -> AnchorViewController {
        let viewController = AnchorViewController()
        viewController.onDismiss = {
            item = nil
        }
        return viewController
    }

    func updateUIViewController(
        _ viewController: AnchorViewController,
        context: Context
    ) {
        viewController.update(
            items: items,
            selectedItem: item
        )
    }

    static func dismantleUIViewController(
        _ uiViewController: AnchorViewController,
        coordinator: ()
    ) {
        uiViewController.dismissForDismantle()
    }
}
