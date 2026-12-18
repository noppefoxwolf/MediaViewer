import AVFoundation
import UIKit
import XCTest
@testable import MediaViewer
@testable import MediaViewerBuiltins

@MainActor
final class BuiltinsTests: XCTestCase {
    private func timeLabel(in seekbar: Seekbar) -> UILabel? {
        let stackView = seekbar.subviews.first as? UIStackView
        return stackView?.arrangedSubviews.last as? UILabel
    }

    func testSeekbarTimeFormatter() {
        XCTAssertEqual(SeekbarTimeFormatter.string(for: nil), "--:--")
        XCTAssertEqual(SeekbarTimeFormatter.string(for: .invalid), "--:--")
        XCTAssertEqual(SeekbarTimeFormatter.string(for: .indefinite), "--:--")
        XCTAssertEqual(SeekbarTimeFormatter.string(for: CMTime(seconds: -5, preferredTimescale: 600)), "--:--")
        XCTAssertEqual(SeekbarTimeFormatter.string(for: CMTime(seconds: .nan, preferredTimescale: 600)), "--:--")
        XCTAssertEqual(SeekbarTimeFormatter.string(for: CMTime(seconds: .infinity, preferredTimescale: 600)), "--:--")

        XCTAssertEqual(SeekbarTimeFormatter.string(for: .zero), "00:00")
        XCTAssertEqual(SeekbarTimeFormatter.string(for: CMTime(seconds: 65, preferredTimescale: 600)), "01:05")
        XCTAssertEqual(SeekbarTimeFormatter.string(for: CMTime(seconds: 3599, preferredTimescale: 600)), "59:59")
        XCTAssertEqual(SeekbarTimeFormatter.string(for: CMTime(seconds: 3600, preferredTimescale: 600)), "01:00:00")
        XCTAssertEqual(SeekbarTimeFormatter.string(for: CMTime(seconds: 3661, preferredTimescale: 600)), "01:01:01")
    }

    func testSeekbarInitializersAndDefaultState() {
        let player = AVPlayer()
        let seekbar1 = Seekbar(player)
        let seekbar2 = Seekbar(player: player)

        for seekbar in [seekbar1, seekbar2] {
            XCTAssertTrue(seekbar.player === player)
            XCTAssertEqual(seekbar.slider.maximumValue, 0)
            XCTAssertEqual(seekbar.playbackButton.accessibilityLabel, "Play")
            XCTAssertEqual(seekbar.slider.accessibilityLabel, "Seek position")
            XCTAssertEqual(timeLabel(in: seekbar)?.text, "--:-- / --:--")
            XCTAssertEqual(timeLabel(in: seekbar)?.accessibilityValue, "--:-- of --:--")
        }
    }

    func testSeekbarTimeLabelUpdatesViaScrubAndDuration() {
        let player = AVPlayer()
        let seekbar = Seekbar(player)
        let label = timeLabel(in: seekbar)

        seekbar.slider.minimumValue = -10
        seekbar.slider.maximumValue = 10000

        seekbar.slider.value = 0
        seekbar.slider.sendActions(for: .valueChanged)
        XCTAssertEqual(label?.text, "00:00 / --:--")
        XCTAssertEqual(seekbar.slider.accessibilityValue, "00:00 of --:--")

        seekbar.slider.value = 65
        seekbar.slider.sendActions(for: .valueChanged)
        XCTAssertEqual(label?.text, "01:05 / --:--")

        seekbar.slider.value = 3661
        seekbar.slider.sendActions(for: .valueChanged)
        XCTAssertEqual(label?.text, "01:01:01 / --:--")

        seekbar.slider.value = -5
        seekbar.slider.sendActions(for: .valueChanged)
        XCTAssertEqual(label?.text, "--:-- / --:--")

        seekbar.addObserveDuration(nil)
        XCTAssertEqual(seekbar.slider.maximumValue, 0)
        XCTAssertEqual(label?.text, "--:-- / --:--")
    }

    func testSeekbarUpdatePlayerResetsState() {
        let player1 = AVPlayer()
        let player2 = AVPlayer()
        let seekbar = Seekbar(player1)

        seekbar.slider.maximumValue = 120
        seekbar.slider.value = 30
        seekbar.slider.sendActions(for: .valueChanged)
        XCTAssertEqual(timeLabel(in: seekbar)?.text, "00:30 / --:--")

        seekbar.updatePlayer(player1)
        XCTAssertEqual(seekbar.slider.value, 30)

        seekbar.updatePlayer(player2)
        XCTAssertTrue(seekbar.player === player2)
        XCTAssertEqual(seekbar.slider.value, 0)
        XCTAssertEqual(seekbar.slider.maximumValue, 0)
        XCTAssertEqual(timeLabel(in: seekbar)?.text, "--:-- / --:--")
    }

    func testSeekbarPlaybackButtonAccessibilityLabelTracksRate() async {
        let player = AVPlayer()
        let seekbar = Seekbar(player)
        XCTAssertEqual(seekbar.playbackButton.accessibilityLabel, "Play")

        player.play()
        for _ in 0..<20 where seekbar.playbackButton.accessibilityLabel != "Pause" {
            await Task.yield()
        }
        XCTAssertEqual(seekbar.playbackButton.accessibilityLabel, "Pause")

        player.pause()
        for _ in 0..<20 where seekbar.playbackButton.accessibilityLabel != "Play" {
            await Task.yield()
        }
        XCTAssertEqual(seekbar.playbackButton.accessibilityLabel, "Play")
    }

    func testImagePreviewItemViewControllerZoomScales() {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 1200, height: 1200))
        let largeImage = renderer.image { _ in }

        let vc = ImagePreviewItemViewController(image: largeImage)
        vc.loadViewIfNeeded()

        XCTAssertEqual(vc.scrollView.minimumZoomScale, 1.0)
        XCTAssertEqual(vc.scrollView.zoomScale, 1.0)
        XCTAssertEqual(vc.doubleTapGesture.numberOfTapsRequired, 2)
        XCTAssertTrue(vc.viewForZooming(in: vc.scrollView) === vc.imageView)

        vc.view.frame = CGRect(x: 0, y: 0, width: 300, height: 300)
        vc.view.layoutIfNeeded()
        XCTAssertEqual(vc.scrollView.maximumZoomScale, 4.0, accuracy: 0.001)

        vc.scrollView.setZoomScale(2.0, animated: false)
        XCTAssertEqual(vc.scrollView.zoomScale, 2.0, accuracy: 0.001)
    }

    func testPlayerPreviewItemViewControllerDefaults() {
        let player = AVPlayer()
        let vc = PlayerPreviewItemViewController(player: player)
        vc.loadViewIfNeeded()

        let unavailableView = vc.view.subviews.compactMap { $0 as? UIContentUnavailableView }.first
        XCTAssertNotNil(unavailableView)
        XCTAssertEqual(unavailableView?.isHidden, true)
    }

    func testThumbnailViewControllerLoadsImage() async {
        let expected = UIImage()
        let vc = ThumbnailViewController {
            expected
        }
        vc.loadViewIfNeeded()

        for _ in 0..<20 where vc.thumbnailImageView.image == nil {
            await Task.yield()
        }
        XCTAssertTrue(vc.thumbnailImageView.image === expected)
        XCTAssertEqual(vc.thumbnailImageView.contentMode, .scaleAspectFit)
    }

    func testThumbnailViewControllerCancelsTaskOnDeinit() async {
        let (cancelStream, cancelContinuation) = AsyncStream<Void>.makeStream()

        do {
            let vc = ThumbnailViewController {
                await withTaskCancellationHandler {
                    try? await Task.sleep(for: .seconds(60))
                    return nil
                } onCancel: {
                    cancelContinuation.yield()
                    cancelContinuation.finish()
                }
            }
            _ = vc.view
        }

        var cancelled = false
        for await _ in cancelStream {
            cancelled = true
            break
        }
        XCTAssertTrue(cancelled)
    }
}
