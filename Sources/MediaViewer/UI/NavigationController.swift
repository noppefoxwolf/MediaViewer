import UIKit

@MainActor
protocol NavigationBarUIDelegate: AnyObject {
    func dismissActionTriggered()
    func presentActivityActionTriggered()
}

final class NavigationController: UINavigationController {
    private let barViewController = BarViewController()
    
    weak var uiDelegate: (any NavigationBarUIDelegate)? {
        get { barViewController.uiDelegate }
        set { barViewController.uiDelegate = newValue }
    }
    
    var activityBarButtonItem: UIBarButtonItem? {
        barViewController.navigationItem.rightBarButtonItem
    }
    
    var barBackgroundView: UIView {
        barViewController.view
    }
    
    init() {
        super.init(rootViewController: barViewController)
    }
    
    required init?(coder aDecoder: NSCoder) { fatalError() }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        super.setToolbarHidden(true, animated: false)
        
        let navigationBarAppearance = UINavigationBarAppearance()
        navigationBarAppearance.configureWithTransparentBackground()
        navigationBar.standardAppearance = navigationBarAppearance
        navigationBar.compactAppearance = navigationBarAppearance
        navigationBar.scrollEdgeAppearance = navigationBarAppearance
        navigationBar.compactScrollEdgeAppearance = navigationBarAppearance
        navigationBar.tintColor = .white
    }
}

private final class BarViewController: UIViewController {
    weak var uiDelegate: (any NavigationBarUIDelegate)? = nil
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "xmark"),
            primaryAction: UIAction { [weak self] _ in
                self?.uiDelegate?.dismissActionTriggered()
            }
        )
        
        if #unavailable(iOS 19) {
            navigationItem.leftBarButtonItem?.setBackgroundImage(.makeBarBackground(), for: .normal, barMetrics: .default)
        }
        
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "ellipsis"),
            primaryAction: UIAction { [weak self] _ in
                self?.uiDelegate?.presentActivityActionTriggered()
            }
        )
        
        if #unavailable(iOS 19) {
            navigationItem.rightBarButtonItem?.setBackgroundImage(.makeBarBackground(), for: .normal, barMetrics: .default)
        }
    }
}
