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
    
    private let bottomAttachmentGradientView: GradientView = {
        let view = GradientView()
        view.isUserInteractionEnabled = false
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
    
    private var currentAttachmentID: AnySendableHashable? = nil
    private var pageAttachmentViewController: UIViewController? = nil
    private var itemAttachmentViews: [UIView] = []
    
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
        guard previewPages.indices.contains(currentPreviewItemIndex) else {
            updatePageAttachment()
            return
        }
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
        updatePageAttachment()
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
        
        view.addSubview(bottomAttachmentGradientView)
        view.addSubview(bottomAttachmentStackView)
        NSLayoutConstraint.activate([
            bottomAttachmentStackView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            view.safeAreaLayoutGuide.trailingAnchor.constraint(equalTo: bottomAttachmentStackView.trailingAnchor, constant: 16),
            view.safeAreaLayoutGuide.bottomAnchor.constraint(equalTo: bottomAttachmentStackView.bottomAnchor, constant: 8),
            bottomAttachmentGradientView.topAnchor.constraint(equalTo: bottomAttachmentStackView.topAnchor, constant: -32),
            bottomAttachmentGradientView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bottomAttachmentGradientView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottomAttachmentGradientView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        
        refreshCurrentPreviewItem()
        pageViewController.delegate = self
        pageViewController.dataSource = self
        pageViewController.onPageChanged = { [weak self] viewController in
            guard let previewItemVC = viewController as? PreviewItemViewController else { return }
            self?.currentPreviewItemIndex = previewItemVC.index
            self?.updatePageAttachment()
        }
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(onTap))
        contentContainerView.addGestureRecognizer(tapGesture)
        
        let panGesture = UIPanGestureRecognizer()
        panGesture.delegate = self
        panGesture.addTarget(self, action: #selector(onPan))
        view.addGestureRecognizer(panGesture)
        
        let longPressGesture = UILongPressGestureRecognizer()
        longPressGesture.delegate = self
        longPressGesture.addTarget(self, action: #selector(onLongPress))
        view.addGestureRecognizer(longPressGesture)
    }
    
    public func setItemAttachmentViews(_ views: [UIView], animated: Bool = true) {
        let oldViews = itemAttachmentViews
        itemAttachmentViews = views
        
        guard animated, isViewLoaded, view.window != nil else {
            rebuildBottomAttachmentStackView()
            return
        }
        
        let removedViews = oldViews.filter { old in
            !views.contains(where: { $0 === old })
        }
        let addedViews = views.filter { new in
            !oldViews.contains(where: { $0 === new })
        }
        
        for view in addedViews {
            view.alpha = 0
            view.isHidden = true
            bottomAttachmentStackView.addArrangedSubview(view)
        }
        view.layoutIfNeeded()
        
        UIView.animate(withDuration: UINavigationController.hideShowBarDuration) { [weak self] in
            for view in removedViews {
                view.alpha = 0
                view.isHidden = true
            }
            for view in addedViews {
                view.alpha = 1
                view.isHidden = false
            }
            self?.updateBottomAttachmentGradientVisibility()
            self?.view.layoutIfNeeded()
        } completion: { [weak self] _ in
            for view in removedViews {
                self?.bottomAttachmentStackView.removeArrangedSubview(view)
                view.removeFromSuperview()
            }
        }
    }
    
    private func updatePageAttachment() {
        let nextAttachment = currentPreviewItem?.attachment
        if currentAttachmentID == nextAttachment?.id {
            return
        }
        
        if let existing = pageAttachmentViewController {
            bottomAttachmentStackView.removeArrangedSubview(existing.view)
            existing.digup()
            pageAttachmentViewController = nil
        }
        currentAttachmentID = nextAttachment?.id
        
        if let nextAttachmentVC = nextAttachment?.makeViewController() {
            addChild(nextAttachmentVC)
            nextAttachmentVC.view.translatesAutoresizingMaskIntoConstraints = false
            pageAttachmentViewController = nextAttachmentVC
            rebuildBottomAttachmentStackView()
            nextAttachmentVC.didMove(toParent: self)
        } else {
            rebuildBottomAttachmentStackView()
        }
    }
    
    private func rebuildBottomAttachmentStackView() {
        for subview in bottomAttachmentStackView.arrangedSubviews {
            bottomAttachmentStackView.removeArrangedSubview(subview)
            subview.removeFromSuperview()
        }
        if let pageAttachmentView = pageAttachmentViewController?.view {
            bottomAttachmentStackView.addArrangedSubview(pageAttachmentView)
        }
        for view in itemAttachmentViews {
            bottomAttachmentStackView.addArrangedSubview(view)
        }
        updateBottomAttachmentGradientVisibility()
    }
    
    private var hasVisibleBottomAttachments: Bool {
        pageAttachmentViewController != nil || !itemAttachmentViews.isEmpty
    }
    
    private func updateBottomAttachmentGradientVisibility() {
        let shouldShow = hasVisibleBottomAttachments && !internalNavigationController.isNavigationBarHidden
        bottomAttachmentGradientView.alpha = shouldShow ? 1 : 0
    }
    
    private func setBottomAttachmentHidden(_ hidden: Bool, animated: Bool) {
        let toAlpha: CGFloat = hidden ? 0 : 1
        let gradientAlpha: CGFloat = (!hidden && hasVisibleBottomAttachments) ? 1 : 0
        
        if animated {
            UIView.animate(withDuration: UINavigationController.hideShowBarDuration) { [weak self] in
                self?.bottomAttachmentStackView.alpha = toAlpha
                self?.bottomAttachmentGradientView.alpha = gradientAlpha
            }
        } else {
            bottomAttachmentStackView.alpha = toAlpha
            bottomAttachmentGradientView.alpha = gradientAlpha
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
    public func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldReceive touch: UITouch
    ) -> Bool {
        if let touchedView = touch.view, touchedView.isDescendant(of: bottomAttachmentStackView) {
            return false
        }
        return true
    }
    
    public func gestureRecognizerShouldBegin(
        _ gestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        guard let panGesture = gestureRecognizer as? UIPanGestureRecognizer else {
            return true
        }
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
            updatePageAttachment()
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

private final class GradientView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }
    private var gradientLayer: CAGradientLayer { layer as! CAGradientLayer }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        gradientLayer.colors = [
            UIColor.clear.cgColor,
            UIColor.black.withAlphaComponent(0.65).cgColor
        ]
        gradientLayer.locations = [0, 1]
    }
    
    required init?(coder: NSCoder) { fatalError() }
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
