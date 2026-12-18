import UIKit

final class DismissAnimator: Animator {
    private weak var previewController: PreviewController?

    init(previewController: PreviewController?) {
        self.previewController = previewController
        super.init()
    }

    override func interruptibleAnimator(
        using transitionContext: any UIViewControllerContextTransitioning
    ) -> any UIViewImplicitlyAnimating {
        let animator = UIViewPropertyAnimator(
            duration: transitionDuration(using: transitionContext),
            curve: .linear
        )
        guard let previewController else {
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
