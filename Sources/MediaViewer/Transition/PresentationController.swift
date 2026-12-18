import UIKit

final class PresentationController: UIPresentationController {
    override func presentationTransitionWillBegin() {
        containerView?.backgroundColor = .clear
        guard let presentedView,
              let previewController = presentedViewController as? PreviewController else {
            return
        }
        containerView?.addSubview(presentedView)

        previewController
            .topView?
            .alpha = 0
        previewController
            .navigationBarOverlay
            .alpha = 0

        let fromTransition: CGAffineTransform
        let fromScale: Double
        let transitionView = previewController.currentTransitionView
        if let containerView,
           let transitionView,
           containerView.bounds.width > 0,
           transitionView.bounds.width > 0 {
            let point = transitionView
                .convert(transitionView.bounds, to: containerView)
                .applying(.init(
                    translationX: -containerView.bounds.midX,
                    y: -containerView.bounds.midY
                ))
            fromTransition = CGAffineTransform(translationX: point.midX, y: point.midY)
            fromScale = transitionView.bounds.width / containerView.bounds.width
        } else {
            fromTransition = .identity
            fromScale = 0.85
        }
        previewController
            .topView?
            .layer
            .transform = CATransform3DMakeAffineTransform(
                fromTransition.scaledBy(x: fromScale, y: fromScale)
            )
    }

    override func dismissalTransitionDidEnd(_ completed: Bool) {
        if completed {
            presentedView?.removeFromSuperview()
        }
    }
}
