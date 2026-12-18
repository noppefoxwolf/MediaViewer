import SwiftUI
import UIKit
import XCTest
@testable import MediaViewer

@MainActor
private final class StubPanGestureRecognizer: UIPanGestureRecognizer {
    var stubVelocity: CGPoint = .zero

    override func velocity(in view: UIView?) -> CGPoint {
        stubVelocity
    }
}

@MainActor
final class PreviewControllerTests: XCTestCase {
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

    func testClampingOnShrinkAndEmptyReset() {
        let controller = PreviewController()
        let firstPage = PreviewPage(viewControllerProvider: { UIViewController() })
        let secondPage = PreviewPage(viewControllerProvider: { UIViewController() })
        controller.previewPages = [firstPage, secondPage]
        controller.currentPreviewItemIndex = 1
        controller.loadViewIfNeeded()

        XCTAssertTrue(controller.currentPreviewItem === secondPage)
        XCTAssertEqual((controller.pageViewController.viewControllers?.first as? PreviewItemViewController)?.index, 1)

        controller.previewPages = [firstPage]
        XCTAssertEqual(controller.currentPreviewItemIndex, 0)
        XCTAssertTrue(controller.currentPreviewItem === firstPage)
        XCTAssertEqual((controller.pageViewController.viewControllers?.first as? PreviewItemViewController)?.index, 0)

        controller.currentPreviewItemIndex = 2
        controller.previewPages = []
        XCTAssertEqual(controller.currentPreviewItemIndex, 0)
        XCTAssertNil(controller.currentPreviewItem)
        XCTAssertFalse(controller.pageViewController.viewControllers?.first is PreviewItemViewController)
    }

    func testPageViewControllerDataSourceBeforeAfterAndFallback() throws {
        let controller = PreviewController()
        let pages = [
            PreviewPage(viewControllerProvider: { UIViewController() }),
            PreviewPage(viewControllerProvider: { UIViewController() }),
            PreviewPage(viewControllerProvider: { UIViewController() }),
        ]
        controller.previewPages = pages
        controller.currentPreviewItemIndex = 1
        controller.loadViewIfNeeded()

        let middleVC = try XCTUnwrap(controller.pageViewController.viewControllers?.first)
        let beforeVC = try XCTUnwrap(
            controller.pageViewController(controller.pageViewController, viewControllerBefore: middleVC) as? PreviewItemViewController
        )
        let afterVC = try XCTUnwrap(
            controller.pageViewController(controller.pageViewController, viewControllerAfter: middleVC) as? PreviewItemViewController
        )

        XCTAssertEqual(beforeVC.index, 0)
        XCTAssertEqual(afterVC.index, 2)

        XCTAssertNil(controller.pageViewController(controller.pageViewController, viewControllerBefore: beforeVC))
        XCTAssertNil(controller.pageViewController(controller.pageViewController, viewControllerAfter: afterVC))

        let nonItemVC = UIViewController()
        XCTAssertNil(controller.pageViewController(controller.pageViewController, viewControllerBefore: nonItemVC))
        XCTAssertNil(controller.pageViewController(controller.pageViewController, viewControllerAfter: nonItemVC))
    }

    func testCurrentPreviewItemIndexSynchronizationOnPageTransition() {
        let controller = PreviewController()
        let pages = [
            PreviewPage(viewControllerProvider: { UIViewController() }),
            PreviewPage(viewControllerProvider: { UIViewController() }),
        ]
        controller.previewPages = pages
        controller.currentPreviewItemIndex = 0
        controller.loadViewIfNeeded()

        let nextItemVC = PreviewItemViewController(pages[1], index: 1)
        controller.pageViewController.setViewControllers([nextItemVC], direction: .forward, animated: false)

        controller.pageViewController(
            controller.pageViewController,
            didFinishAnimating: true,
            previousViewControllers: [],
            transitionCompleted: false
        )
        XCTAssertEqual(controller.currentPreviewItemIndex, 0)

        controller.pageViewController(
            controller.pageViewController,
            didFinishAnimating: true,
            previousViewControllers: [],
            transitionCompleted: true
        )
        XCTAssertEqual(controller.currentPreviewItemIndex, 1)
        XCTAssertTrue(controller.currentPreviewItem === pages[1])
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

    func testIsCurrentItemZoomedWithNestedScrollViewBlocksVerticalPan() async throws {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let hostVC = UIViewController()
        window.rootViewController = hostVC
        window.makeKeyAndVisible()

        let nestedScrollView = UIScrollView()
        nestedScrollView.minimumZoomScale = 1.0
        nestedScrollView.maximumZoomScale = 3.0
        nestedScrollView.zoomScale = 1.0

        let page = PreviewPage(viewControllerProvider: {
            let contentVC = UIViewController()
            let container = UIView()
            contentVC.view.addSubview(container)
            container.addSubview(nestedScrollView)
            return contentVC
        })

        let controller = PreviewController()
        controller.previewPages = [page]
        hostVC.present(controller, animated: false)
        controller.loadViewIfNeeded()

        let itemVC = try XCTUnwrap(controller.pageViewController.viewControllers?.first as? PreviewItemViewController)
        itemVC.loadViewIfNeeded()
        for _ in 0..<20 where nestedScrollView.superview == nil {
            await Task.yield()
        }
        XCTAssertNotNil(nestedScrollView.superview)

        let pan = StubPanGestureRecognizer()
        pan.stubVelocity = CGPoint(x: 0, y: 300)

        XCTAssertTrue(controller.gestureRecognizerShouldBegin(pan))

        nestedScrollView.zoomScale = 1.005
        XCTAssertTrue(controller.gestureRecognizerShouldBegin(pan))

        nestedScrollView.zoomScale = 1.5
        XCTAssertFalse(controller.gestureRecognizerShouldBegin(pan))

        nestedScrollView.zoomScale = 1.0
        pan.stubVelocity = CGPoint(x: 300, y: 50)
        XCTAssertFalse(controller.gestureRecognizerShouldBegin(pan))
    }

    func testSetAndClearItemAttachmentOwnerDoesNotCrashBeforeAndAfterLoad() {
        let controller = PreviewController()
        let ownerA = NSObject()
        let ownerB = NSObject()

        controller.setItemAttachment(owner: ownerA, animated: false) { Text("Controls") }
        controller.clearItemAttachment(owner: ownerB, animated: false)
        controller.clearItemAttachment(owner: ownerA, animated: false)

        controller.loadViewIfNeeded()
        controller.setItemAttachment(owner: ownerA, animated: true) { Text("Controls") }
        controller.clearItemAttachment(owner: nil, animated: true)
    }

    func testInteractiveTransitionWithoutContextInvokesCompletionCleanly() {
        let transition = InteractiveTransition()
        transition.update(0.5)

        var cancelCalled = false
        transition.cancel {
            cancelCalled = true
        }
        XCTAssertTrue(cancelCalled)

        var finishCalled = false
        transition.finish {
            finishCalled = true
        }
        XCTAssertTrue(finishCalled)

        transition.cancel(completion: nil)
        transition.finish(completion: nil)
    }
}
