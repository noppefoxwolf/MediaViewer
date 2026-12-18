public import UIKit

extension PreviewController {
    @objc func onTap(_ gesture: UITapGestureRecognizer) {
        setChromeHidden(!internalNavigationController.isNavigationBarHidden, animated: true)
    }

    @objc func onPan(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: view)
        switch gesture.state {
        case .began:
            guard presentedViewController == nil,
                  !isBeingDismissed,
                  !isBeingPresented,
                  presentingViewController != nil,
                  presenter.interactiveTransition == nil else {
                return
            }
            presenter.interactiveTransition = InteractiveTransition()
            wasBarHidden = internalNavigationController.isNavigationBarHidden
            setChromeHidden(true, animated: true)
            dismiss(animated: true)
        case .changed:
            guard let interactiveTransition = presenter.interactiveTransition else { return }
            let height = view.bounds.height
            guard height > 0 else { return }
            let percentComplete = translation.y / height
            interactiveTransition.reversed = percentComplete < 0
            interactiveTransition.update(abs(percentComplete))
        case .ended:
            guard let interactiveTransition = presenter.interactiveTransition else { return }
            let velocity = gesture.velocity(in: view)
            let projectedTranslationY = translation.y + velocity.y * 0.15
            let sameDirection = (translation.y == 0) || ((projectedTranslationY > 0) == (translation.y > 0))
            if sameDirection && abs(projectedTranslationY) > 60 {
                interactiveTransition.reversed = projectedTranslationY < 0
                interactiveTransition.finish { [weak self] in
                    self?.clearInteractiveTransition(interactiveTransition)
                }
            } else {
                cancelInteractiveTransition(interactiveTransition)
            }
        case .cancelled, .failed:
            guard let interactiveTransition = presenter.interactiveTransition else { return }
            cancelInteractiveTransition(interactiveTransition)
        default:
            break
        }
    }

    @objc func onLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        presentActivityActionTriggered()
    }

    private func clearInteractiveTransition(_ transition: InteractiveTransition) {
        if presenter.interactiveTransition === transition {
            presenter.interactiveTransition = nil
        }
    }

    private func cancelInteractiveTransition(_ transition: InteractiveTransition) {
        transition.cancel { [weak self] in
            self?.clearInteractiveTransition(transition)
        }
        setChromeHidden(wasBarHidden, animated: true)
    }

    private var isCurrentItemZoomed: Bool {
        guard let itemVC = pageViewController.viewControllers?.first as? PreviewItemViewController else {
            return false
        }
        return containsZoomedScrollView(in: itemVC.view)
    }

    private func containsZoomedScrollView(in view: UIView) -> Bool {
        if let scrollView = view as? UIScrollView,
           scrollView.zoomScale > scrollView.minimumZoomScale + 0.01 {
            return true
        }
        return view.subviews.contains { containsZoomedScrollView(in: $0) }
    }
}

extension PreviewController: UIGestureRecognizerDelegate {
    public func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldReceive touch: UITouch
    ) -> Bool {
        guard gestureRecognizer is UIPanGestureRecognizer,
              let touchView = touch.view else {
            return true
        }
        let isInsideControl = sequence(first: touchView, next: { $0.superview })
            .contains { $0 is UIControl }
        return !isInsideControl
    }

    public func gestureRecognizerShouldBegin(
        _ gestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        guard let panGesture = gestureRecognizer as? UIPanGestureRecognizer else {
            return true
        }
        guard presentedViewController == nil,
              !isBeingDismissed,
              !isBeingPresented,
              presentingViewController != nil,
              presenter.interactiveTransition == nil,
              !isCurrentItemZoomed else {
            return false
        }
        let velocity = panGesture.velocity(in: panGesture.view)
        return abs(velocity.y) > abs(velocity.x)
    }

    public func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRequireFailureOf otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        guard gestureRecognizer === tapGesture,
              let otherTap = otherGestureRecognizer as? UITapGestureRecognizer else {
            return false
        }
        return otherTap.numberOfTapsRequired == 2
    }
}
