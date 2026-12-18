public import UIKit

open class WorkaroundNavigationController: UINavigationController {
    var onNavigationBarHiddenChanged: ((Bool, Bool) -> Void)?
    
    // workaround: always use hidesBarsOnTap
    private let tapGesture = UITapGestureRecognizer()
    open override var hidesBarsOnTap: Bool {
        get {
            tapGesture.view != nil
        }
        set {
            view.removeGestureRecognizer(tapGesture)
            tapGesture.removeTarget(self, action: #selector(onTap))
            if newValue {
                tapGesture.addTarget(self, action: #selector(onTap))
                view.addGestureRecognizer(tapGesture)
            }
        }
    }
    
    @objc private func onTap(_ gesture: UITapGestureRecognizer) {
        setNavigationBarHidden(!isNavigationBarHidden, animated: true)
    }
    
    // workaround: No re-layout when navigation bar is hidden
    private var _isNavigationBarHidden: Bool = false
    public override var isNavigationBarHidden: Bool {
        get { _isNavigationBarHidden }
        set { _isNavigationBarHidden = newValue }
    }
    
    open override func viewDidLoad() {
        super.viewDidLoad()
        super.setToolbarHidden(true, animated: false)
    }
    
    public override func setNavigationBarHidden(_ hidden: Bool, animated: Bool) {
        guard isNavigationBarHidden != hidden else { return }
        isNavigationBarHidden = hidden
        onNavigationBarHiddenChanged?(hidden, animated)
        
        let toTransform: CGAffineTransform
        if hidden {
            toTransform = CGAffineTransform(
                translationX: 0,
                y: -(view.safeAreaInsets.top + navigationBar.bounds.height)
            )
        } else {
            toTransform = .identity
        }
        
        if animated {
            let animator = UIViewPropertyAnimator(
                duration: UINavigationController.hideShowBarDuration,
                curve: .easeInOut
            )
            animator.addAnimations { [weak self] in
                self?.navigationBar.transform = toTransform
            }
            animator.startAnimation()
        } else {
            navigationBar.transform = toTransform
        }
    }
}
