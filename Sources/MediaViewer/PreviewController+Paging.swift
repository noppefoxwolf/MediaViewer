public import UIKit

extension PreviewController {
    func moveToPage(at index: Int, direction: UIPageViewController.NavigationDirection) {
        guard previewPages.indices.contains(index) else { return }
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
        guard let previewItemViewController = viewController as? PreviewItemViewController else {
            return nil
        }
        let beforeIndex = previewItemViewController.index - 1
        guard previewPages.indices.contains(beforeIndex) else { return nil }
        let page = previewPages[beforeIndex]
        return PreviewItemViewController(page, index: beforeIndex)
    }

    public func pageViewController(
        _ pageViewController: UIPageViewController,
        viewControllerAfter viewController: UIViewController
    ) -> UIViewController? {
        guard let previewItemViewController = viewController as? PreviewItemViewController else {
            return nil
        }
        let afterIndex = previewItemViewController.index + 1
        guard previewPages.indices.contains(afterIndex) else { return nil }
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
        let currentViewController = pageViewController.viewControllers?.first as? PreviewItemViewController
        if let currentViewController {
            currentPreviewItemIndex = currentViewController.index
            updatePageAttachment()
        }
    }
}
