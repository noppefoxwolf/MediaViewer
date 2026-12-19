import MediaViewerCore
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
            presenter.interactiveTransition = InteractiveTransition(previewController: self)
            wasBarHidden = internalNavigationController.isNavigationBarHidden
            setChromeHidden(true, animated: true)
            dismiss(animated: true)
        case .changed:
            guard let interactiveTransition = presenter.interactiveTransition,
                  let progress = DismissPanMath.progress(
                    translationY: Double(translation.y),
                    containerHeight: Double(view.bounds.height)
                  ) else {
                return
            }
            interactiveTransition.reversed = progress.reversed
            interactiveTransition.update(CGFloat(progress.percentComplete))
        case .ended:
            guard let interactiveTransition = presenter.interactiveTransition else { return }
            let velocity = gesture.velocity(in: view)
            let decision = DismissPanMath.decision(
                translationY: Double(translation.y),
                velocityY: Double(velocity.y)
            )
            if decision.shouldFinish {
                interactiveTransition.reversed = decision.reversed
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
        guard let itemView = pageViewController.viewControllers?.first?.view else {
            return false
        }
        return containsZoomedScrollView(in: itemView)
    }

    func registerDoubleTapFailureRequirements(in rootView: UIView) {
        for gesture in rootView.gestureRecognizers ?? [] {
            guard let otherTap = gesture as? UITapGestureRecognizer,
                  otherTap !== tapGesture,
                  otherTap.numberOfTapsRequired >= 2 else {
                continue
            }
            tapGesture.require(toFail: otherTap)
        }
        for subview in rootView.subviews {
            registerDoubleTapFailureRequirements(in: subview)
        }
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
        return otherTap.numberOfTapsRequired >= 2
    }
}
