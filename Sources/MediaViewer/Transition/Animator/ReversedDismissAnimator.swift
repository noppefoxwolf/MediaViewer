import UIKit

final class ReversedDismissAnimator: Animator {
    override func interruptibleAnimator(
        using transitionContext: any UIViewControllerContextTransitioning
    ) -> any UIViewImplicitlyAnimating {
        let previewController = transitionContext.viewController(forKey: .from) as! PreviewController
        let animator = UIViewPropertyAnimator(
            duration: transitionDuration(using: transitionContext),
            curve: .linear
        )
        animator.addAnimations {
            transitionContext.containerView.backgroundColor = .clear
            previewController
                .topView?
                .layer
                .transform = CATransform3DMakeTranslation(
                    0,
                    -transitionContext.containerView.bounds.height,
                    0
                )
        }
        animator.addCompletion { _ in
            MainActor.assumeIsolated {
                let didComplete = !transitionContext.transitionWasCancelled
                transitionContext.completeTransition(didComplete)
            }
        }
        return animator
    }
}
