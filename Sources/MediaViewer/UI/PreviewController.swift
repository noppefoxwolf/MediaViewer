public import UIKit
import os

open class PreviewController: UIViewController {
    let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "MediaViewer",
        category: #file
    )
    
    private let presenter = Presenter()
    
    public var previewPages: [PreviewPage] = [] {
        didSet {
            refreshCurrentPreviewItem()
        }
    }
    public weak var delegate: (any PreviewControllerDelegate)? = nil
    
    let internalNavigationController = NavigationController(
        navigationBarClass: UINavigationBar.self,
        toolbarClass: nil
    )
    
    private let bottomAttachmentStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 8
        stackView.alignment = .fill
        stackView.translatesAutoresizingMaskIntoConstraints = false
        return stackView
    }()
    
    var wasBarHidden: Bool = false
    
    let pageViewController = PageViewController(
        transitionStyle: .scroll,
        navigationOrientation: .horizontal,
        options: [.interPageSpacing : UIStackView.spacingUseSystem]
    )
    
    public var currentPreviewItemIndex: Int = 0
    
    public var currentPreviewItem: PreviewPage? {
        guard previewPages.indices.contains(currentPreviewItemIndex) else { return nil }
        return previewPages[currentPreviewItemIndex]
    }
    
    public func refreshCurrentPreviewItem() {
        guard previewPages.indices.contains(currentPreviewItemIndex) else { return }
        let page = previewPages[currentPreviewItemIndex]
        let vc = PreviewItemViewController(
            page,
            index: currentPreviewItemIndex
        )
        pageViewController.setViewControllers(
            [vc],
            direction: .forward,
            animated: false
        )
    }
    
    public init() {
        super.init(nibName: nil, bundle: nil)
        transitioningDelegate = presenter
        modalPresentationStyle = .custom
    }
    
    public required init?(coder: NSCoder) { fatalError() }
    
    open override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        embed(internalNavigationController)
        internalNavigationController.setViewControllers([pageViewController], animated: false)
        internalNavigationController.onNavigationBarHiddenChanged = { [weak self] hidden, animated in
            self?.setBottomAttachmentHidden(hidden, animated: animated)
        }
        
        view.addSubview(bottomAttachmentStackView)
        NSLayoutConstraint.activate([
            bottomAttachmentStackView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            view.safeAreaLayoutGuide.trailingAnchor.constraint(equalTo: bottomAttachmentStackView.trailingAnchor, constant: 16),
            view.safeAreaLayoutGuide.bottomAnchor.constraint(equalTo: bottomAttachmentStackView.bottomAnchor, constant: 8),
        ])
        
        refreshCurrentPreviewItem()
        pageViewController.delegate = self
        pageViewController.dataSource = self
        pageViewController.uiDelegate = self
        
        let panGesture = UIPanGestureRecognizer()
        panGesture.delegate = self
        panGesture.addTarget(self, action: #selector(onPan))
        view.addGestureRecognizer(panGesture)
        
        let longPressGesture = UILongPressGestureRecognizer()
        longPressGesture.addTarget(self, action: #selector(onLongPress))
        view.addGestureRecognizer(longPressGesture)
    }
    
    public func setBottomAttachmentViews(_ views: [UIView]) {
        for subview in bottomAttachmentStackView.arrangedSubviews {
            bottomAttachmentStackView.removeArrangedSubview(subview)
            subview.removeFromSuperview()
        }
        for view in views {
            bottomAttachmentStackView.addArrangedSubview(view)
        }
    }
    
    private func setBottomAttachmentHidden(_ hidden: Bool, animated: Bool) {
        let toAlpha: CGFloat = hidden ? 0 : 1
        let toTransform: CGAffineTransform = hidden
            ? CGAffineTransform(
                translationX: 0,
                y: view.safeAreaInsets.bottom + bottomAttachmentStackView.bounds.height + 16
            )
            : .identity
        
        if animated {
            let animator = UIViewPropertyAnimator(
                duration: UINavigationController.hideShowBarDuration,
                curve: .easeInOut
            )
            animator.addAnimations { [weak self] in
                self?.bottomAttachmentStackView.alpha = toAlpha
                self?.bottomAttachmentStackView.transform = toTransform
            }
            animator.startAnimation()
        } else {
            bottomAttachmentStackView.alpha = toAlpha
            bottomAttachmentStackView.transform = toTransform
        }
    }
    
    @objc private func onPan(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: gesture.view)
        switch gesture.state {
        case .began:
            presenter.interactiveTransition = InteractiveTransition()
            wasBarHidden = internalNavigationController.isNavigationBarHidden
            internalNavigationController.setBarHidden(true, animated: true)
            dismiss(animated: true)
        case .changed:
            let percentComplete = translation.y / gesture.view!.bounds.height
            if percentComplete < 0 {
                if !presenter.reversedDismiss {
                    presenter.reversedDismiss.toggle()
                }
            } else {
                if presenter.reversedDismiss {
                    presenter.reversedDismiss.toggle()
                }
            }
            presenter.interactiveTransition?.reversed = presenter.reversedDismiss
            presenter.interactiveTransition?.update(abs(percentComplete))
        case .ended:
            if abs(translation.y) > 60 {
                presenter.interactiveTransition?.finish()
                presenter.interactiveTransition = nil
            } else {
                presenter.interactiveTransition?.cancel()
                presenter.interactiveTransition = nil
                internalNavigationController.setBarHidden(wasBarHidden, animated: true)
            }
        case .cancelled, .failed:
            presenter.interactiveTransition?.cancel()
            presenter.interactiveTransition = nil
            internalNavigationController.setBarHidden(wasBarHidden, animated: true)
        default:
            break
        }
    }
    
    @objc private func onLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        presentActivityActionTriggered()
    }
}

extension PreviewController: UIGestureRecognizerDelegate {
    public func gestureRecognizerShouldBegin(
        _ gestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        let panGesture = gestureRecognizer as? UIPanGestureRecognizer
        guard let panGesture else { return false }
        let velocity = panGesture.velocity(in: panGesture.view)
        return abs(velocity.y) > abs(velocity.x)
    }
}

extension PreviewController: UIPageViewControllerDataSource {
    public func pageViewController(
        _ pageViewController: UIPageViewController,
        viewControllerBefore viewController: UIViewController
    ) -> UIViewController? {
        let previewItemViewController = viewController as! PreviewItemViewController
        let beforeIndex = previewItemViewController.index - 1
        guard previewPages.indices.contains(beforeIndex) else { return nil }
        let page = previewPages[beforeIndex]
        return PreviewItemViewController(page, index: beforeIndex)
    }
    
    public func pageViewController(
        _ pageViewController: UIPageViewController,
        viewControllerAfter viewController: UIViewController
    ) -> UIViewController? {
        let previewItemViewController = viewController as! PreviewItemViewController
        let afterIndex = previewItemViewController.index + 1
        guard previewPages.indices.contains(afterIndex) else { return nil }
        let page = previewPages[afterIndex]
        return PreviewItemViewController(page, index: afterIndex)
    }
}

extension PreviewController: UIPageViewControllerDelegate {
    public func pageViewController(_ pageViewController: UIPageViewController, didFinishAnimating finished: Bool, previousViewControllers: [UIViewController], transitionCompleted completed: Bool) {
        let currentViewController = pageViewController.viewControllers?.first as? PreviewItemViewController
        if let currentViewController {
            currentPreviewItemIndex = currentViewController.index
        }
    }
}

extension PreviewController: PageViewControllerUIDelegate {
    func dismissActionTriggered() {
        internalNavigationController.setBarHidden(true, animated: true)
        dismiss(animated: true)
    }
    
    func presentActivityActionTriggered() {
        guard previewPages.indices.contains(currentPreviewItemIndex) else { return }
        let page = previewPages[currentPreviewItemIndex]
        let configuration = page.makeActivityItemsConfiguration()
        guard let configuration else { return }
        let vc = UIActivityViewController(
            activityItemsConfiguration: configuration
        )
        vc.popoverPresentationController?.sourceItem = pageViewController.navigationItem.rightBarButtonItem
        present(vc, animated: true)
    }
}

// MARK: utils
extension PreviewController {
    internal var currentTransitionView: UIView? {
        guard let currentPreviewItem else { return nil }
        return delegate?.previewController(self, transitionViewFor: currentPreviewItem)
    }
    
    internal var topView: UIView? {
        internalNavigationController
            .topViewController?
            .view
    }
}

public extension UIViewController {
    var mediaPreviewController: PreviewController? {
        sequence(first: parent, next: { $0?.parent })
            .compactMap { $0 as? PreviewController }
            .first
    }
}
