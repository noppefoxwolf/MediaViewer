import XCTest
import UIKit
@testable import MediaViewer

@MainActor
final class MediaViewerTests: XCTestCase {
    func testCurrentPreviewItemBounds() {
        let controller = PreviewController()
        let firstPage = PreviewPage(viewControllerProvider: { UIViewController() })
        let secondPage = PreviewPage(viewControllerProvider: { UIViewController() })
        controller.previewPages = [firstPage, secondPage]

        controller.currentPreviewItemIndex = 0
        XCTAssertTrue(controller.currentPreviewItem === firstPage)

        controller.currentPreviewItemIndex = 1
        XCTAssertTrue(controller.currentPreviewItem === secondPage)

        controller.currentPreviewItemIndex = -1
        XCTAssertNil(controller.currentPreviewItem)

        controller.currentPreviewItemIndex = 2
        XCTAssertNil(controller.currentPreviewItem)
    }

    func testPreviewPageProviders() async {
        let expectedVC = UIViewController()
        let expectedThumbnailVC = UIViewController()
        let page = PreviewPage(
            viewControllerProvider: { expectedVC },
            thumbnailViewControllerProvider: { expectedThumbnailVC }
        )

        let vc = await page.makeViewController()
        XCTAssertTrue(vc === expectedVC)
        XCTAssertTrue(page.makeThumbnailViewController() === expectedThumbnailVC)
        XCTAssertNil(page.makeActivityItemsConfiguration())
    }
}
