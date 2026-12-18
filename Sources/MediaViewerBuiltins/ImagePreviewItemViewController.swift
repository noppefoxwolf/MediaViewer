public import UIKit

public final class ImagePreviewItemViewController: UIViewController, UIScrollViewDelegate {

    let scrollView = UIScrollView()
    let imageView = UIImageView()
    let doubleTapGesture = UITapGestureRecognizer()
    let image: UIImage

    public init(image: UIImage) {
        self.image = image
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    public override func loadView() {
        view = scrollView
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        scrollView.delegate = self
        scrollView.showsVerticalScrollIndicator = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.contentInsetAdjustmentBehavior = .never

        // Hide scroll edge blur effects on iOS 26+ so they do not linger at the top during dismiss transitions.
        if #available(iOS 26.0, visionOS 26.0, *) {
            scrollView.topEdgeEffect.isHidden = true
            scrollView.bottomEdgeEffect.isHidden = true
        }

        imageView.backgroundColor = .clear
        imageView.contentMode = .scaleAspectFit
        imageView.isUserInteractionEnabled = true
        scrollView.addSubview(imageView)
        imageView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            imageView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            imageView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            imageView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            imageView.heightAnchor.constraint(equalTo: scrollView.heightAnchor)
        ])

        imageView.image = image

        doubleTapGesture.addTarget(self, action: #selector(handleDoubleTapGesture))
        doubleTapGesture.numberOfTapsRequired = 2
        imageView.addGestureRecognizer(doubleTapGesture)

        scrollView.minimumZoomScale = 1.0
        scrollView.maximumZoomScale = 3.0
        scrollView.zoomScale = 1.0
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateMaximumZoomScale()
    }

    public override func viewWillTransition(
        to size: CGSize,
        with coordinator: any UIViewControllerTransitionCoordinator
    ) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate { [weak self] _ in
            guard let self else { return }
            if self.scrollView.zoomScale > self.scrollView.minimumZoomScale + 0.01 {
                self.scrollView.setZoomScale(self.scrollView.minimumZoomScale, animated: false)
            }
        }
    }

    private func updateMaximumZoomScale() {
        let boundsSize = scrollView.bounds.size
        let imageSize = image.size
        guard boundsSize.width > 0, boundsSize.height > 0,
              imageSize.width > 0, imageSize.height > 0 else {
            scrollView.maximumZoomScale = 3.0
            return
        }
        let fitScale = min(boundsSize.width / imageSize.width, boundsSize.height / imageSize.height)
        let naturalScale = fitScale > 0 ? (1.0 / fitScale) : 3.0
        scrollView.maximumZoomScale = max(3.0, min(naturalScale, 8.0))
    }

    private var displayedImageRect: CGRect {
        let containerSize = imageView.bounds.size
        let imageSize = image.size
        guard containerSize.width > 0, containerSize.height > 0,
              imageSize.width > 0, imageSize.height > 0 else {
            return imageView.bounds
        }
        let scale = min(containerSize.width / imageSize.width, containerSize.height / imageSize.height)
        let width = imageSize.width * scale
        let height = imageSize.height * scale
        return CGRect(
            x: (containerSize.width - width) / 2,
            y: (containerSize.height - height) / 2,
            width: width,
            height: height
        )
    }

    @objc private func handleDoubleTapGesture(_ gestureRecognizer: UITapGestureRecognizer) {
        if scrollView.zoomScale <= scrollView.minimumZoomScale + 0.01 {
            let rawPoint = gestureRecognizer.location(in: imageView)
            let imageRect = displayedImageRect
            let tapPoint = CGPoint(
                x: min(max(rawPoint.x, imageRect.minX), imageRect.maxX),
                y: min(max(rawPoint.y, imageRect.minY), imageRect.maxY)
            )

            let newZoomScale = min(scrollView.maximumZoomScale, 3.0)
            let xSize = scrollView.bounds.size.width / newZoomScale
            let ySize = scrollView.bounds.size.height / newZoomScale
            let zoomRect = CGRect(
                x: tapPoint.x - xSize / 2,
                y: tapPoint.y - ySize / 2,
                width: xSize,
                height: ySize
            )

            scrollView.zoom(to: zoomRect, animated: true)
        } else {
            scrollView.setZoomScale(scrollView.minimumZoomScale, animated: true)
        }
    }

    public func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        imageView
    }
}
