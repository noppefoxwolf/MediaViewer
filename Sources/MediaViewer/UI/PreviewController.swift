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
    
    let internalNavigationController = NavigationController()
    
    private let contentContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .clear
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private let navigationBarOverlayView: NavigationBarOverlayView = {
        let view = NavigationBarOverlayView()
        view.backgroundColor = .clear
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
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
        
        view.addSubview(contentContainerView)
        NSLayoutConstraint.activate([
            contentContainerView.topAnchor.constraint(equalTo: view.topAnchor),
            view.bottomAnchor.constraint(equalTo: contentContainerView.bottomAnchor),
            contentContainerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: contentContainerView.trailingAnchor),
        ])
        
        addChild(pageViewController)
        contentContainerView.addSubview(pageViewController.view)
        pageViewController.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            pageViewController.view.topAnchor.constraint(equalTo: contentContainerView.topAnchor),
            contentContainerView.bottomAnchor.constraint(equalTo: pageViewController.view.bottomAnchor),
            pageViewController.view.leadingAnchor.constraint(equalTo: contentContainerView.leadingAnchor),
            contentContainerView.trailingAnchor.constraint(equalTo: pageViewController.view.trailingAnchor),
        ])
        pageViewController.didMove(toParent: self)
        
        view.addSubview(navigationBarOverlayView)
        NSLayoutConstraint.activate([
            navigationBarOverlayView.topAnchor.constraint(equalTo: view.topAnchor),
            view.bottomAnchor.constraint(equalTo: navigationBarOverlayView.bottomAnchor),
            navigationBarOverlayView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: navigationBarOverlayView.trailingAnchor),
        ])
        
        addChild(internalNavigationController)
        navigationBarOverlayView.addSubview(internalNavigationController.view)
        internalNavigationController.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            internalNavigationController.view.topAnchor.constraint(equalTo: navigationBarOverlayView.topAnchor),
            navigationBarOverlayView.bottomAnchor.constraint(equalTo: internalNavigationController.view.bottomAnchor),
            internalNavigationController.view.leadingAnchor.constraint(equalTo: navigationBarOverlayView.leadingAnchor),
            navigationBarOverlayView.trailingAnchor.constraint(equalTo: internalNavigationController.view.trailingAnchor),
        ])
        internalNavigationController.didMove(toParent: self)
        navigationBarOverlayView.navigationControllerView = internalNavigationController.view
        navigationBarOverlayView.barBackgroundView = internalNavigationController.barBackgroundView
        internalNavigationController.uiDelegate = self
        
        view.addSubview(bottomAttachmentStackView)
        NSLayoutConstraint.activate([
            bottomAttachmentStackView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            view.safeAreaLayoutGuide.trailingAnchor.constraint(equalTo: bottomAttachmentStackView.trailingAnchor, constant: 16),
            view.safeAreaLayoutGuide.bottomAnchor.constraint(equalTo: bottomAttachmentStackView.bottomAnchor, constant: 8),
        ])
        
        refreshCurrentPreviewItem()
        pageViewController.delegate = self
        pageViewController.dataSource = self
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(onTap))
        contentContainerView.addGestureRecognizer(tapGesture)
        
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
    
    @objc private func onTap(_ gesture: UITapGestureRecognizer) {
        setChromeHidden(!internalNavigationController.isNavigationBarHidden, animated: true)
    }
    
    private func setChromeHidden(_ hidden: Bool, animated: Bool) {
        internalNavigationController.setNavigationBarHidden(hidden, animated: animated)
        setBottomAttachmentHidden(hidden, animated: animated)
    }
    
    @objc private func onPan(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: gesture.view)
        switch gesture.state {
        case .began:
            presenter.interactiveTransition = InteractiveTransition()
            wasBarHidden = internalNavigationController.isNavigationBarHidden
            setChromeHidden(true, animated: true)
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
                setChromeHidden(wasBarHidden, animated: true)
            }
        case .cancelled, .failed:
            presenter.interactiveTransition?.cancel()
            presenter.interactiveTransition = nil
            setChromeHidden(wasBarHidden, animated: true)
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

extension PreviewController: NavigationBarUIDelegate {
    func dismissActionTriggered() {
        setChromeHidden(true, animated: true)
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
        vc.popoverPresentationController?.sourceItem = internalNavigationController.activityBarButtonItem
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
        contentContainerView
    }
}

private final class NavigationBarOverlayView: UIView {
    weak var navigationControllerView: UIView?
    weak var barBackgroundView: UIView?
    
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let hitView = super.hitTest(point, with: event) else {
            return nil
        }
        if hitView === self || hitView === navigationControllerView || hitView === barBackgroundView {
            return nil
        }
        return hitView
    }
}

public extension UIViewController {
    var mediaPreviewController: PreviewController? {
        sequence(first: parent, next: { $0?.parent })
            .compactMap { $0 as? PreviewController }
            .first
    }
}
