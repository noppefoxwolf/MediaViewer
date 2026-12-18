import UIKit

final class PresentationController: UIPresentationController {
    private weak var previewController: PreviewController?

    init(
        presentedViewController: UIViewController,
        presenting presentingViewController: UIViewController?,
        previewController: PreviewController?
    ) {
        self.previewController = previewController
        super.init(
            presentedViewController: presentedViewController,
            presenting: presentingViewController
        )
    }

    override func presentationTransitionWillBegin() {
        containerView?.backgroundColor = .clear
        guard let presentedView,
              let previewController else {
            return
        }
        containerView?.addSubview(presentedView)
        presentedView.frame = frameOfPresentedViewInContainerView
        presentedView.layoutIfNeeded()

        previewController
            .topView?
            .alpha = 0
        previewController
            .navigationBarOverlay
            .alpha = 0

        let fromTransition: CGAffineTransform
        let fromScale: CGFloat
        let transitionView = previewController.currentTransitionView
        if let containerView,
           let transitionView,
           transitionView.window != nil,
           containerView.bounds.width > 0 {
            let convertedRect = transitionView.convert(transitionView.bounds, to: containerView)
            if convertedRect.width > 0 {
                let point = convertedRect.applying(.init(
                    translationX: -containerView.bounds.midX,
                    y: -containerView.bounds.midY
                ))
                fromTransition = CGAffineTransform(translationX: point.midX, y: point.midY)
                fromScale = convertedRect.width / containerView.bounds.width
            } else {
                fromTransition = .identity
                fromScale = 0.85
            }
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
