import SwiftUI
import Testing
import UIKit
@testable import MediaViewer
@testable import MediaViewerSwiftUI

@MainActor
private final class SelectionBox {
    var value: PreviewPage? = nil
}

@MainActor
private struct TestHostView: View {
    @Binding var selectedItem: PreviewPage?
    let items: [PreviewPage]

    var body: some View {
        Color.clear
            .mediaViewer(item: $selectedItem, items: items)
    }
}

@Suite
@MainActor
struct MediaViewerModifierTests {
    @Test
    func modifierViewConstruction() {
        let page = PreviewPage(viewControllerProvider: { UIViewController() })
        let view = Color.clear.mediaViewer(item: .constant(page), items: [page])
        #expect(type(of: view) != EmptyView.self)
    }

    @Test
    func modifierPresentsAndDismissesPreviewControllerInWindow() async throws {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let page1 = PreviewPage(viewControllerProvider: { UIViewController() })
        let page2 = PreviewPage(viewControllerProvider: { UIViewController() })
        let selection = SelectionBox()

        let binding = Binding<PreviewPage?>(
            get: { selection.value },
            set: { selection.value = $0 }
        )

        let hostingController = UIHostingController(
            rootView: TestHostView(selectedItem: binding, items: [page1, page2])
        )
        window.rootViewController = hostingController
        window.makeKeyAndVisible()
        hostingController.view.layoutIfNeeded()

        #expect(hostingController.presentedViewController == nil)

        selection.value = page2
        hostingController.rootView = TestHostView(selectedItem: binding, items: [page1, page2])
        hostingController.view.layoutIfNeeded()

        for _ in 0..<20 where hostingController.presentedViewController == nil {
            await Task.yield()
        }

        let presented = try #require(hostingController.presentedViewController as? PreviewController)
        #expect(presented.currentPreviewItemIndex == 1)
        #expect(presented.previewPages.count == 2)

        selection.value = nil
        hostingController.rootView = TestHostView(selectedItem: binding, items: [page1, page2])
        hostingController.view.layoutIfNeeded()
        #expect(presented.isBeingDismissed || hostingController.presentedViewController == nil)
    }
}
