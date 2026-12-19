import MediaViewerCore
public import SwiftUI
public import UIKit

open class PreviewController: UIViewController {
    let presenter = Presenter()

    public var previewPages: [PreviewPage] = [] {
        didSet {
            if previewPages.isEmpty, currentPreviewItemIndex != 0 {
                currentPreviewItemIndex = 0
            }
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
    var isKeyboardPaging: Bool = false
    var keyboardPagingGeneration: Int = 0
    lazy var tapGesture = UITapGestureRecognizer(target: self, action: #selector(onTap))

    let pageViewController = PageViewController(
        transitionStyle: .scroll,
        navigationOrientation: .horizontal,
        options: [.interPageSpacing: 20]
    )

    var currentPreviewItemViewController: PreviewItemViewController? {
        pageViewController.viewControllers?.first as? PreviewItemViewController
    }

    public var currentPreviewItemIndex: Int = 0 {
        didSet {
            guard isViewLoaded,
                  !previewPages.isEmpty,
                  currentPreviewItemViewController?.index != currentPreviewItemIndex else {
                return
            }
            refreshCurrentPreviewItem()
        }
    }

    public var currentPreviewItem: PreviewPage? {
        guard PageIndexMath.isValidIndex(currentPreviewItemIndex, count: previewPages.count) else { return nil }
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
        let clampedIndex = PageIndexMath.clampedIndex(currentPreviewItemIndex, count: previewPages.count)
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
        presenter.previewController = self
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
        bottomAttachmentModel.selectPageAction = { [weak self] targetIndex in
            guard let self, targetIndex != self.currentPreviewItemIndex else { return }
            let direction: UIPageViewController.NavigationDirection =
                targetIndex > self.currentPreviewItemIndex ? .forward : .reverse
            self.moveToPage(at: targetIndex, direction: direction)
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
        pageViewController.view.addGestureRecognizer(panGesture)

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

    func updatePageAttachment() {
        let pageGroup = PageGroupIndicatorState.resolve(
            attachmentIDs: previewPages.map { $0.attachment?.id },
            currentIndex: currentPreviewItemIndex
        )
        bottomAttachmentModel.setAttachment(currentPreviewItem?.attachment, pageGroup: pageGroup)
    }

    func setChromeHidden(_ hidden: Bool, animated: Bool) {
        internalNavigationController.setNavigationBarHidden(hidden, animated: animated)
        bottomAttachmentModel.setHidden(hidden, animated: animated)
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

public extension UIViewController {
    var mediaPreviewController: PreviewController? {
        sequence(first: parent, next: { $0?.parent })
            .compactMap { $0 as? PreviewController }
            .first
    }
}
