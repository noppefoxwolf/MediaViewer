public import SwiftUI
public import UIKit

open class PreviewController: UIViewController {
    private let presenter = Presenter()

    public var previewPages: [PreviewPage] = [] {
        didSet {
            refreshCurrentPreviewItem()
        }
    }
    public weak var delegate: (any PreviewControllerDelegate)? = nil

    let internalNavigationController = NavigationController()

    private let navigationBarOverlayView: NavigationBarOverlayView = {
        let view = NavigationBarOverlayView()
        view.backgroundColor = .clear
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let bottomAttachmentModel = BottomAttachmentModel()
    private lazy var rootHostingController: UIHostingController<PreviewRootView> = {
        let hostingController = UIHostingController(
            rootView: PreviewRootView(
                pageViewController: pageViewController,
                model: bottomAttachmentModel
            )
        )
        hostingController.view.backgroundColor = .clear
        return hostingController
    }()

    var wasBarHidden: Bool = false
    private var isKeyboardPaging: Bool = false
    private var keyboardPagingGeneration: Int = 0
    private lazy var tapGesture = UITapGestureRecognizer(target: self, action: #selector(onTap))

    let pageViewController = PageViewController(
        transitionStyle: .scroll,
        navigationOrientation: .horizontal,
        options: [.interPageSpacing: 20]
    )

    public var currentPreviewItemIndex: Int = 0 {
        didSet {
            guard isViewLoaded,
                  (pageViewController.viewControllers?.first as? PreviewItemViewController)?.index != currentPreviewItemIndex else {
                return
            }
            refreshCurrentPreviewItem()
        }
    }

    public var currentPreviewItem: PreviewPage? {
        guard previewPages.indices.contains(currentPreviewItemIndex) else { return nil }
        return previewPages[currentPreviewItemIndex]
    }

    public func refreshCurrentPreviewItem() {
        guard isViewLoaded else { return }
        guard !previewPages.isEmpty else {
            pageViewController.setViewControllers(
                [UIViewController()],
                direction: .forward,
                animated: false
            )
            updatePageAttachment()
            return
        }
        let clampedIndex = min(max(currentPreviewItemIndex, 0), previewPages.count - 1)
        let page = previewPages[clampedIndex]
        let vc = PreviewItemViewController(
            page,
            index: clampedIndex
        )
        pageViewController.setViewControllers(
            [vc],
            direction: .forward,
            animated: false
        )
        if currentPreviewItemIndex != clampedIndex {
            currentPreviewItemIndex = clampedIndex
        }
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

        embed(rootHostingController)
        bottomAttachmentModel.dismissAction = DismissMediaViewerAction { [weak self] in
            self?.dismissActionTriggered()
        }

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
        navigationBarOverlayView.navigationBar = internalNavigationController.navigationBar
        internalNavigationController.uiDelegate = self

        refreshCurrentPreviewItem()
        pageViewController.delegate = self
        pageViewController.dataSource = self

        tapGesture.delegate = self
        pageViewController.view.addGestureRecognizer(tapGesture)

        let panGesture = UIPanGestureRecognizer()
        panGesture.delegate = self
        panGesture.addTarget(self, action: #selector(onPan))
        view.addGestureRecognizer(panGesture)

        let longPressGesture = UILongPressGestureRecognizer()
        longPressGesture.addTarget(self, action: #selector(onLongPress))
        pageViewController.view.addGestureRecognizer(longPressGesture)
    }

    open override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        becomeFirstResponder()
    }

    open override var canBecomeFirstResponder: Bool {
        true
    }

    open override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        var handled = false
        for press in presses {
            guard let key = press.key else { continue }
            switch key.keyCode {
            case .keyboardLeftArrow:
                moveToPage(at: currentPreviewItemIndex - 1, direction: .reverse)
                handled = true
            case .keyboardRightArrow:
                moveToPage(at: currentPreviewItemIndex + 1, direction: .forward)
                handled = true
            case .keyboardEscape:
                dismissActionTriggered()
                handled = true
            default:
                break
            }
        }
        if !handled {
            super.pressesBegan(presses, with: event)
        }
    }

    private func moveToPage(at index: Int, direction: UIPageViewController.NavigationDirection) {
        guard previewPages.indices.contains(index) else { return }
        let page = previewPages[index]
        let vc = PreviewItemViewController(page, index: index)
        let shouldAnimate = !isKeyboardPaging
        if shouldAnimate {
            isKeyboardPaging = true
        }
        keyboardPagingGeneration &+= 1
        let generation = keyboardPagingGeneration
        pageViewController.setViewControllers([vc], direction: direction, animated: shouldAnimate) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.keyboardPagingGeneration == generation else { return }
                self.isKeyboardPaging = false
            }
        }
        currentPreviewItemIndex = index
        updatePageAttachment()
    }

    public func setItemAttachment<Content: View>(
        owner: AnyObject? = nil,
        animated: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        bottomAttachmentModel.setItemAttachment(
            AnyView(content()),
            ownerID: owner.map(ObjectIdentifier.init),
            animated: animated && isViewLoaded && view.window != nil
        )
    }

    public func clearItemAttachment(owner: AnyObject? = nil, animated: Bool = true) {
        bottomAttachmentModel.clearItemAttachment(
            ownerID: owner.map(ObjectIdentifier.init),
            animated: animated && isViewLoaded && view.window != nil
        )
    }

    private func updatePageAttachment() {
        bottomAttachmentModel.setAttachment(currentPreviewItem?.attachment)
    }

    private func setBottomAttachmentHidden(_ hidden: Bool, animated: Bool) {
        bottomAttachmentModel.setHidden(hidden, animated: animated)
    }

    @objc private func onTap(_ gesture: UITapGestureRecognizer) {
        setChromeHidden(!internalNavigationController.isNavigationBarHidden, animated: true)
    }

    private func setChromeHidden(_ hidden: Bool, animated: Bool) {
        internalNavigationController.setNavigationBarHidden(hidden, animated: animated)
        setBottomAttachmentHidden(hidden, animated: animated)
    }

    @objc private func onPan(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: view)
        switch gesture.state {
        case .began:
            guard presentedViewController == nil,
                  !isBeingDismissed,
                  !isBeingPresented,
                  presentingViewController != nil,
                  presenter.interactiveTransition == nil else {
                return
            }
            presenter.interactiveTransition = InteractiveTransition()
            wasBarHidden = internalNavigationController.isNavigationBarHidden
            setChromeHidden(true, animated: true)
            dismiss(animated: true)
        case .changed:
            guard let interactiveTransition = presenter.interactiveTransition else { return }
            let height = view.bounds.height
            guard height > 0 else { return }
            let percentComplete = translation.y / height
            interactiveTransition.reversed = percentComplete < 0
            interactiveTransition.update(abs(percentComplete))
        case .ended:
            guard let interactiveTransition = presenter.interactiveTransition else { return }
            let velocity = gesture.velocity(in: view)
            let projectedTranslationY = translation.y + velocity.y * 0.15
            let sameDirection = (translation.y == 0) || ((projectedTranslationY > 0) == (translation.y > 0))
            if sameDirection && abs(projectedTranslationY) > 60 {
                interactiveTransition.reversed = projectedTranslationY < 0
                interactiveTransition.finish { [weak self] in
                    if self?.presenter.interactiveTransition === interactiveTransition {
                        self?.presenter.interactiveTransition = nil
                    }
                }
            } else {
                interactiveTransition.cancel { [weak self] in
                    if self?.presenter.interactiveTransition === interactiveTransition {
                        self?.presenter.interactiveTransition = nil
                    }
                }
                setChromeHidden(wasBarHidden, animated: true)
            }
        case .cancelled, .failed:
            guard let interactiveTransition = presenter.interactiveTransition else { return }
            interactiveTransition.cancel { [weak self] in
                if self?.presenter.interactiveTransition === interactiveTransition {
                    self?.presenter.interactiveTransition = nil
                }
            }
            setChromeHidden(wasBarHidden, animated: true)
        default:
            break
        }
    }

    @objc private func onLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        presentActivityActionTriggered()
    }

    private var isCurrentItemZoomed: Bool {
        guard let itemVC = pageViewController.viewControllers?.first as? PreviewItemViewController else {
            return false
        }
        return containsZoomedScrollView(in: itemVC.view)
    }

    private func containsZoomedScrollView(in view: UIView) -> Bool {
        if let scrollView = view as? UIScrollView,
           scrollView.zoomScale > scrollView.minimumZoomScale + 0.01 {
            return true
        }
        return view.subviews.contains { containsZoomedScrollView(in: $0) }
    }
}

extension PreviewController: UIGestureRecognizerDelegate {
    public func gestureRecognizerShouldBegin(
        _ gestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        guard let panGesture = gestureRecognizer as? UIPanGestureRecognizer else {
            return true
        }
        guard presentedViewController == nil,
              !isBeingDismissed,
              !isBeingPresented,
              presentingViewController != nil,
              presenter.interactiveTransition == nil,
              !isCurrentItemZoomed else {
            return false
        }
        let velocity = panGesture.velocity(in: panGesture.view)
        return abs(velocity.y) > abs(velocity.x)
    }

    public func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRequireFailureOf otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        guard gestureRecognizer === tapGesture,
              let otherTap = otherGestureRecognizer as? UITapGestureRecognizer else {
            return false
        }
        return otherTap.numberOfTapsRequired == 2
    }
}

extension PreviewController: UIPageViewControllerDataSource {
    public func pageViewController(
        _ pageViewController: UIPageViewController,
        viewControllerBefore viewController: UIViewController
    ) -> UIViewController? {
        guard let previewItemViewController = viewController as? PreviewItemViewController else {
            return nil
        }
        let beforeIndex = previewItemViewController.index - 1
        guard previewPages.indices.contains(beforeIndex) else { return nil }
        let page = previewPages[beforeIndex]
        return PreviewItemViewController(page, index: beforeIndex)
    }

    public func pageViewController(
        _ pageViewController: UIPageViewController,
        viewControllerAfter viewController: UIViewController
    ) -> UIViewController? {
        guard let previewItemViewController = viewController as? PreviewItemViewController else {
            return nil
        }
        let afterIndex = previewItemViewController.index + 1
        guard previewPages.indices.contains(afterIndex) else { return nil }
        let page = previewPages[afterIndex]
        return PreviewItemViewController(page, index: afterIndex)
    }
}

extension PreviewController: UIPageViewControllerDelegate {
    public func pageViewController(_ pageViewController: UIPageViewController, didFinishAnimating finished: Bool, previousViewControllers: [UIViewController], transitionCompleted completed: Bool) {
        guard completed else { return }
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
        vc.completionWithItemsHandler = { [weak self] _, _, _, _ in
            Task { @MainActor [weak self] in
                self?.becomeFirstResponder()
            }
        }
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
        rootHostingController.view
    }

    internal var navigationBarOverlay: UIView {
        navigationBarOverlayView
    }
}

private final class NavigationBarOverlayView: UIView {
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

public extension UIViewController {
    var mediaPreviewController: PreviewController? {
        sequence(first: parent, next: { $0?.parent })
            .compactMap { $0 as? PreviewController }
            .first
    }
}
