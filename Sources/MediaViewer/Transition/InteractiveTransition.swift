import UIKit

final class InteractiveTransition: NSObject, UIViewControllerInteractiveTransitioning {
    private weak var transitionContext: UIViewControllerContextTransitioning?
    var reversed: Bool = false

    func startInteractiveTransition(_ transitionContext: any UIViewControllerContextTransitioning) {
        self.transitionContext = transitionContext
    }

    private var previewControllerView: UIView? {
        guard let transitionContext = transitionContext,
              let previewController = transitionContext.viewController(forKey: .from) as? PreviewController else {
            return nil
        }
        return previewController.topView
    }

    private func animateToPosition(
        transform: CATransform3D,
        backgroundColor: UIColor,
        completion: @escaping @MainActor (Bool) -> Void
    ) {
        guard let transitionContext = transitionContext,
              let view = previewControllerView else {
            completion(true)
            return
        }

        UIView.animate(
            withDuration: CATransaction.animationDuration(),
            delay: 0,
            options: .curveEaseOut
        ) {
            view.layer.transform = transform
            transitionContext.containerView.backgroundColor = backgroundColor
        } completion: { finished in
            MainActor.assumeIsolated {
                completion(finished)
            }
        }
    }

    func update(_ percentComplete: CGFloat) {
        guard let transitionContext = transitionContext else { return }

        let clampedPercent = max(0.0, min(1.0, percentComplete))

        if let view = previewControllerView {
            let translation = transitionContext.containerView.bounds.height * clampedPercent * (reversed ? -1 : 1)
            // Use layer.transform instead of view.transform to avoid triggering safeAreaInsets recalculation during dismiss.
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            view.layer.transform = CATransform3DMakeTranslation(0, translation, 0)
            CATransaction.commit()
            transitionContext.containerView.backgroundColor = UIColor.black.withAlphaComponent(1.0 - clampedPercent)
        }

        transitionContext.updateInteractiveTransition(clampedPercent)
    }

    func cancel(completion: (@MainActor () -> Void)? = nil) {
        guard let transitionContext = transitionContext else {
            completion?()
            return
        }

        transitionContext.cancelInteractiveTransition()

        animateToPosition(
            transform: CATransform3DIdentity,
            backgroundColor: .black
        ) { _ in
            transitionContext.completeTransition(false)
            completion?()
        }
    }

    func finish(completion: (@MainActor () -> Void)? = nil) {
        guard let transitionContext = transitionContext else {
            completion?()
            return
        }

        transitionContext.finishInteractiveTransition()

        let finalTranslation = transitionContext.containerView.bounds.height * (reversed ? -1 : 1)
        let finalTransform = CATransform3DMakeTranslation(0, finalTranslation, 0)

        animateToPosition(
            transform: finalTransform,
            backgroundColor: .clear
        ) { _ in
            transitionContext.completeTransition(true)
            completion?()
        }
    }
}
