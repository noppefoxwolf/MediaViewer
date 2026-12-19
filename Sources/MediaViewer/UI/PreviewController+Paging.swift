import MediaViewerCore
public import UIKit

extension PreviewController {
    func moveToPage(at index: Int, direction: UIPageViewController.NavigationDirection) {
        guard PageIndexMath.isValidIndex(index, count: previewPages.count) else { return }
        let page = previewPages[index]
        let vc = PreviewItemViewController(page, index: index)
        let shouldAnimate = !isKeyboardPaging
        if shouldAnimate {
            isKeyboardPaging = true
        }
        keyboardPagingGeneration &+= 1
        let generation = keyboardPagingGeneration
        pageViewController.setViewControllers([vc], direction: direction, animated: shouldAnimate) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.keyboardPagingGeneration == generation else { return }
                self.isKeyboardPaging = false
            }
        }
        currentPreviewItemIndex = index
        updatePageAttachment()
    }
}

extension PreviewController: UIPageViewControllerDataSource {
    public func pageViewController(
        _ pageViewController: UIPageViewController,
        viewControllerBefore viewController: UIViewController
    ) -> UIViewController? {
        guard let previewItemViewController = viewController as? PreviewItemViewController,
              let beforeIndex = PageIndexMath.beforeIndex(from: previewItemViewController.index, count: previewPages.count) else {
            return nil
        }
        let page = previewPages[beforeIndex]
        return PreviewItemViewController(page, index: beforeIndex)
    }

    public func pageViewController(
        _ pageViewController: UIPageViewController,
        viewControllerAfter viewController: UIViewController
    ) -> UIViewController? {
        guard let previewItemViewController = viewController as? PreviewItemViewController,
              let afterIndex = PageIndexMath.afterIndex(from: previewItemViewController.index, count: previewPages.count) else {
            return nil
        }
        let page = previewPages[afterIndex]
        return PreviewItemViewController(page, index: afterIndex)
    }
}

extension PreviewController: UIPageViewControllerDelegate {
    public func pageViewController(
        _ pageViewController: UIPageViewController,
        didFinishAnimating finished: Bool,
        previousViewControllers: [UIViewController],
        transitionCompleted completed: Bool
    ) {
        guard completed else { return }
        if let currentViewController = currentPreviewItemViewController {
            currentPreviewItemIndex = currentViewController.index
            updatePageAttachment()
            registerDoubleTapFailureRequirements(in: currentViewController.view)
        }
    }
}
