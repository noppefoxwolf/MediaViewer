import SwiftUI
import UIKit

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
