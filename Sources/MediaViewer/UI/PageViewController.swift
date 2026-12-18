import UIKit

final class PageViewController: UIPageViewController {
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
}
