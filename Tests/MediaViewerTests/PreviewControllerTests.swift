import SwiftUI
import Testing
import UIKit
@testable import MediaViewer

@MainActor
private final class StubPanGestureRecognizer: UIPanGestureRecognizer {
    var stubVelocity: CGPoint = .zero

    override func velocity(in view: UIView?) -> CGPoint {
        stubVelocity
    }
}

@Suite
@MainActor
struct PreviewControllerTests {
    @Test
    func currentPreviewItemBounds() {
        let controller = PreviewController()
        let firstPage = PreviewPage(viewControllerProvider: { UIViewController() })
        let secondPage = PreviewPage(viewControllerProvider: { UIViewController() })
        controller.previewPages = [firstPage, secondPage]

        controller.currentPreviewItemIndex = 0
        #expect(controller.currentPreviewItem === firstPage)

        controller.currentPreviewItemIndex = 1
        #expect(controller.currentPreviewItem === secondPage)

        controller.currentPreviewItemIndex = -1
        #expect(controller.currentPreviewItem == nil)

        controller.currentPreviewItemIndex = 2
        #expect(controller.currentPreviewItem == nil)
    }

    @Test
    func clampingOnShrinkAndEmptyReset() {
        let controller = PreviewController()
        let firstPage = PreviewPage(viewControllerProvider: { UIViewController() })
        let secondPage = PreviewPage(viewControllerProvider: { UIViewController() })
        controller.previewPages = [firstPage, secondPage]
        controller.currentPreviewItemIndex = 1
        controller.loadViewIfNeeded()

        #expect(controller.currentPreviewItem === secondPage)
        #expect(controller.currentPreviewItemViewController?.index == 1)

        controller.previewPages = [firstPage]
        #expect(controller.currentPreviewItemIndex == 0)
        #expect(controller.currentPreviewItem === firstPage)
        #expect(controller.currentPreviewItemViewController?.index == 0)

        controller.currentPreviewItemIndex = 2
        controller.previewPages = []
        #expect(controller.currentPreviewItemIndex == 0)
        #expect(controller.currentPreviewItem == nil)
        #expect(!(controller.pageViewController.viewControllers?.first is PreviewItemViewController))
    }

    @Test
    func pageViewControllerDataSourceBeforeAfterAndFallback() throws {
        let controller = PreviewController()
        let pages = [
            PreviewPage(viewControllerProvider: { UIViewController() }),
            PreviewPage(viewControllerProvider: { UIViewController() }),
            PreviewPage(viewControllerProvider: { UIViewController() }),
        ]
        controller.previewPages = pages
        controller.currentPreviewItemIndex = 1
        controller.loadViewIfNeeded()

        let middleVC = try #require(controller.pageViewController.viewControllers?.first)
        let beforeVC = try #require(
            controller.pageViewController(controller.pageViewController, viewControllerBefore: middleVC) as? PreviewItemViewController
        )
        let afterVC = try #require(
            controller.pageViewController(controller.pageViewController, viewControllerAfter: middleVC) as? PreviewItemViewController
        )

        #expect(beforeVC.index == 0)
        #expect(afterVC.index == 2)

        #expect(controller.pageViewController(controller.pageViewController, viewControllerBefore: beforeVC) == nil)
        #expect(controller.pageViewController(controller.pageViewController, viewControllerAfter: afterVC) == nil)

        let nonItemVC = UIViewController()
        #expect(controller.pageViewController(controller.pageViewController, viewControllerBefore: nonItemVC) == nil)
        #expect(controller.pageViewController(controller.pageViewController, viewControllerAfter: nonItemVC) == nil)
    }

    @Test
    func currentPreviewItemIndexSynchronizationOnPageTransition() {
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
        #expect(controller.currentPreviewItemIndex == 0)

        controller.pageViewController(
            controller.pageViewController,
            didFinishAnimating: true,
            previousViewControllers: [],
            transitionCompleted: true
        )
        #expect(controller.currentPreviewItemIndex == 1)
        #expect(controller.currentPreviewItem === pages[1])
    }

    @Test
    func previewPageProviders() async {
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
        #expect(vc === expectedVC)
        #expect(page.makeThumbnailViewController() === expectedThumbnailVC)
        #expect(page.attachment?.makeView() != nil)
        #expect(page.makeActivityItemsConfiguration() == nil)
    }

    @Test
    func isCurrentItemZoomedWithNestedScrollViewBlocksVerticalPan() async throws {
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

        let itemVC = try #require(controller.currentPreviewItemViewController)
        itemVC.loadViewIfNeeded()
        for _ in 0..<20 where nestedScrollView.superview == nil {
            await Task.yield()
        }
        #expect(nestedScrollView.superview != nil)

        let pan = StubPanGestureRecognizer()
        pan.stubVelocity = CGPoint(x: 0, y: 300)

        #expect(controller.gestureRecognizerShouldBegin(pan))

        nestedScrollView.zoomScale = 1.005
        #expect(controller.gestureRecognizerShouldBegin(pan))

        nestedScrollView.zoomScale = 1.5
        #expect(!controller.gestureRecognizerShouldBegin(pan))

        nestedScrollView.zoomScale = 1.0
        pan.stubVelocity = CGPoint(x: 300, y: 50)
        #expect(!controller.gestureRecognizerShouldBegin(pan))
    }

    @Test
    func setAndClearItemAttachmentOwnerDoesNotCrashBeforeAndAfterLoad() {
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

    @Test
    func interactiveTransitionWithoutContextInvokesCompletionCleanly() {
        let transition = InteractiveTransition(previewController: nil)
        transition.update(0.5)

        var cancelCalled = false
        transition.cancel {
            cancelCalled = true
        }
        #expect(cancelCalled)

        var finishCalled = false
        transition.finish {
            finishCalled = true
        }
        #expect(finishCalled)

        transition.cancel(completion: nil)
        transition.finish(completion: nil)
    }

    @Test
    func tapGestureRequiresDoubleTapFailure() {
        let controller = PreviewController()
        controller.loadViewIfNeeded()

        let singleTap = UITapGestureRecognizer()
        let doubleTap = UITapGestureRecognizer()
        doubleTap.numberOfTapsRequired = 2
        let tripleTap = UITapGestureRecognizer()
        tripleTap.numberOfTapsRequired = 3

        #expect(!controller.gestureRecognizer(controller.tapGesture, shouldRequireFailureOf: singleTap))
        #expect(controller.gestureRecognizer(controller.tapGesture, shouldRequireFailureOf: doubleTap))
        #expect(controller.gestureRecognizer(controller.tapGesture, shouldRequireFailureOf: tripleTap))
        #expect(!controller.gestureRecognizer(singleTap, shouldRequireFailureOf: doubleTap))

        let container = UIView()
        let child = UIView()
        child.addGestureRecognizer(doubleTap)
        container.addSubview(child)
        controller.registerDoubleTapFailureRequirements(in: container)
    }
}
