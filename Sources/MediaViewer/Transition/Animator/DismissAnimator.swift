import UIKit

final class DismissAnimator: Animator {
    override func interruptibleAnimator(
        using transitionContext: any UIViewControllerContextTransitioning
    ) -> any UIViewImplicitlyAnimating {
        let animator = UIViewPropertyAnimator(
            duration: transitionDuration(using: transitionContext),
            curve: .linear
        )
        guard let previewController = transitionContext.viewController(forKey: .from) as? PreviewController else {
            animator.addCompletion { _ in
                MainActor.assumeIsolated {
                    transitionContext.completeTransition(false)
                }
            }
            return animator
        }

        animator.addAnimations {
            transitionContext.containerView.backgroundColor = .clear
            previewController
                .topView?
                .layer
                .transform = CATransform3DMakeTranslation(
                    0,
                    transitionContext.containerView.bounds.height,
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
