import AVFoundation
import SwiftUI
import UIKit
import XCTest
@testable import MediaViewer
@testable import MediaViewerBuiltins
@testable import MediaViewerSwiftUI

@MainActor
private final class TestCounter {
    var value = 0
}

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

    func testPreviewControllerEmptyAndClampingAfterLoad() {
        let controller = PreviewController()
        let firstPage = PreviewPage(viewControllerProvider: { UIViewController() })
        let secondPage = PreviewPage(viewControllerProvider: { UIViewController() })
        controller.previewPages = [firstPage, secondPage]
        controller.currentPreviewItemIndex = 1
        controller.loadViewIfNeeded()

        XCTAssertTrue(controller.currentPreviewItem === secondPage)

        controller.previewPages = [firstPage]
        XCTAssertEqual(controller.currentPreviewItemIndex, 0)
        XCTAssertTrue(controller.currentPreviewItem === firstPage)

        controller.previewPages = []
        XCTAssertNil(controller.currentPreviewItem)
        XCTAssertFalse(controller.pageViewController.viewControllers?.first is PreviewItemViewController)
    }

    func testPageViewControllerDataSourceNavigation() throws {
        let controller = PreviewController()
        let pages = [
            PreviewPage(viewControllerProvider: { UIViewController() }),
            PreviewPage(viewControllerProvider: { UIViewController() }),
            PreviewPage(viewControllerProvider: { UIViewController() }),
        ]
        controller.previewPages = pages
        controller.currentPreviewItemIndex = 1
        controller.loadViewIfNeeded()

        let currentVC = try XCTUnwrap(controller.pageViewController.viewControllers?.first)
        let beforeVC = controller.pageViewController(controller.pageViewController, viewControllerBefore: currentVC) as? PreviewItemViewController
        let afterVC = controller.pageViewController(controller.pageViewController, viewControllerAfter: currentVC) as? PreviewItemViewController

        XCTAssertEqual(beforeVC?.index, 0)
        XCTAssertEqual(afterVC?.index, 2)
        XCTAssertNil(controller.pageViewController(controller.pageViewController, viewControllerBefore: UIViewController()))
    }

    func testPreviewPageProviders() async {
        let expectedVC = UIViewController()
        let expectedThumbnailVC = UIViewController()
        let page = PreviewPage(
            viewControllerProvider: { expectedVC },
            thumbnailViewControllerProvider: { expectedThumbnailVC },
            attachment: PreviewAttachment(id: "shared-caption") {
                Text("Caption")
            }
        )

        let vc = await page.makeViewController()
        XCTAssertTrue(vc === expectedVC)
        XCTAssertTrue(page.makeThumbnailViewController() === expectedThumbnailVC)
        XCTAssertNotNil(page.attachment?.makeView())
        XCTAssertNil(page.makeActivityItemsConfiguration())
    }

    func testBottomAttachmentModelSharedIDAndOwnership() {
        let model = BottomAttachmentModel()
        let ownerA = NSObject()
        let ownerB = NSObject()
        let makeCounter = TestCounter()

        let attachment1 = PreviewAttachment(id: "group-1") {
            makeCounter.value += 1
            return Text("First")
        }
        let attachment2 = PreviewAttachment(id: "group-1") {
            makeCounter.value += 1
            return Text("Second")
        }

        model.setAttachment(attachment1)
        model.setAttachment(attachment2)
        XCTAssertEqual(makeCounter.value, 1)
        XCTAssertTrue(model.hasVisibleAttachments)

        model.setItemAttachment(AnyView(Text("Controls A")), ownerID: ObjectIdentifier(ownerA), animated: false)
        model.clearItemAttachment(ownerID: ObjectIdentifier(ownerB), animated: false)
        XCTAssertNotNil(model.itemAttachmentView)

        model.clearItemAttachment(ownerID: ObjectIdentifier(ownerA), animated: false)
        XCTAssertNil(model.itemAttachmentView)
    }

    func testDismissMediaViewerAction() {
        let counter = TestCounter()
        let action = DismissMediaViewerAction {
            counter.value += 1
        }
        action()
        XCTAssertEqual(counter.value, 1)
    }

    func testBuiltinsSeekbarAndViewControllers() {
        let player = AVPlayer()
        let seekbar = Seekbar(player)
        XCTAssertEqual(seekbar.slider.maximumValue, 0)

        let playerVC = PlayerPreviewItemViewController(player: player)
        playerVC.loadViewIfNeeded()
        XCTAssertNotNil(playerVC.view)

        let imageVC = ImagePreviewItemViewController(image: UIImage())
        imageVC.loadViewIfNeeded()
        XCTAssertEqual(imageVC.scrollView.minimumZoomScale, 1.0)
    }

    func testSwiftUIModifierConstruction() {
        let page = PreviewPage(viewControllerProvider: { UIViewController() })
        let view = Color.clear.mediaViewer(item: .constant(page), items: [page])
        XCTAssertNotNil(view)
    }
}
