import UIKit

internal final class NavigationBarOverlayView: UIView {
    weak var navigationControllerView: UIView?
    weak var barBackgroundView: UIView?
    weak var navigationBar: UINavigationBar?

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let hitView = super.hitTest(point, with: event) else {
            return nil
        }
        if hitView === self || hitView === navigationControllerView || hitView === barBackgroundView || hitView === navigationBar {
            return nil
        }
        if let navigationBar, hitView.isDescendant(of: navigationBar) {
            let hasInteractiveAncestor = sequence(first: hitView, next: { $0.superview })
                .prefix(while: { $0 !== navigationBar })
                .contains { view in
                    view is UIControl
                        || !(view.gestureRecognizers?.isEmpty ?? true)
                        || view.isAccessibilityElement
                }
            return hasInteractiveAncestor ? hitView : nil
        }
        return hitView
    }
}
