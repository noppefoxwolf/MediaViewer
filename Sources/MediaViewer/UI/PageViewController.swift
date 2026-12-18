import UIKit

final class PageViewController: UIPageViewController {
    var onPageChanged: ((UIViewController) -> Void)?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        
        // Hide scroll edge blur effects on iOS 26+ so they do not linger at the top during dismiss transitions.
        #if swift(>=6.2)
        if #available(iOS 26.0, visionOS 26.0, *) {
            for case let scrollView as UIScrollView in view.subviews {
                scrollView.topEdgeEffect.isHidden = true
                scrollView.bottomEdgeEffect.isHidden = true
            }
        }
        #endif
    }
    
    override var keyCommands: [UIKeyCommand]? {
        [
            {
                let command = UIKeyCommand(
                    input: UIKeyCommand.inputLeftArrow,
                    modifierFlags: [],
                    action: #selector(backward)
                )
                command.wantsPriorityOverSystemBehavior = true
                return command
            }(),
            {
                let command = UIKeyCommand(
                    input: UIKeyCommand.inputRightArrow,
                    modifierFlags: [],
                    action: #selector(forward)
                )
                command.wantsPriorityOverSystemBehavior = true
                return command
            }()
        ]
    }
    
    @objc func backward() {
        guard let currentViewController = viewControllers?.first else {
            return
        }
        let beforeViewController = dataSource?.pageViewController(self, viewControllerBefore: currentViewController)
        if let beforeViewController {
            setViewControllers(
                [beforeViewController],
                direction: .reverse,
                animated: true,
                completion: nil
            )
            onPageChanged?(beforeViewController)
        }
    }
    
    @objc func forward() {
        guard let currentViewController = viewControllers?.first else {
            return
        }
        let nextViewController = dataSource?.pageViewController(self, viewControllerAfter: currentViewController)
        if let nextViewController {
            setViewControllers(
                [nextViewController],
                direction: .forward,
                animated: true,
                completion: nil
            )
            onPageChanged?(nextViewController)
        }
    }
}
