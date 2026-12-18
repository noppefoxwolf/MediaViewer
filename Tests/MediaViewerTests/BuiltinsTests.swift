import AVFoundation
import Testing
import UIKit
@testable import MediaViewer
@testable import MediaViewerBuiltins

@Suite
@MainActor
struct BuiltinsTests {
    private func timeLabel(in seekbar: Seekbar) -> UILabel? {
        let stackView = seekbar.subviews.first as? UIStackView
        return stackView?.arrangedSubviews.last as? UILabel
    }

    @Test
    func seekbarTimeFormatter() {
        #expect(SeekbarTimeFormatter.string(for: nil) == "--:--")
        #expect(SeekbarTimeFormatter.string(for: .invalid) == "--:--")
        #expect(SeekbarTimeFormatter.string(for: .indefinite) == "--:--")
        #expect(SeekbarTimeFormatter.string(for: CMTime(seconds: -5, preferredTimescale: 600)) == "--:--")
        #expect(SeekbarTimeFormatter.string(for: CMTime(seconds: .nan, preferredTimescale: 600)) == "--:--")
        #expect(SeekbarTimeFormatter.string(for: CMTime(seconds: .infinity, preferredTimescale: 600)) == "--:--")

        #expect(SeekbarTimeFormatter.string(for: .zero) == "00:00")
        #expect(SeekbarTimeFormatter.string(for: CMTime(seconds: 65, preferredTimescale: 600)) == "01:05")
        #expect(SeekbarTimeFormatter.string(for: CMTime(seconds: 3599, preferredTimescale: 600)) == "59:59")
        #expect(SeekbarTimeFormatter.string(for: CMTime(seconds: 3600, preferredTimescale: 600)) == "01:00:00")
        #expect(SeekbarTimeFormatter.string(for: CMTime(seconds: 3661, preferredTimescale: 600)) == "01:01:01")
    }

    @Test
    func seekbarInitializersAndDefaultState() {
        let player = AVPlayer()
        let seekbar1 = Seekbar(player)
        let seekbar2 = Seekbar(player: player)

        for seekbar in [seekbar1, seekbar2] {
            #expect(seekbar.player === player)
            #expect(seekbar.slider.maximumValue == 0)
            #expect(seekbar.playbackButton.accessibilityLabel == "Play")
            #expect(seekbar.slider.accessibilityLabel == "Seek position")
            #expect(timeLabel(in: seekbar)?.text == "--:-- / --:--")
            #expect(timeLabel(in: seekbar)?.accessibilityValue == "--:-- of --:--")
        }
    }

    @Test
    func seekbarTimeLabelUpdatesViaScrubAndDuration() {
        let player = AVPlayer()
        let seekbar = Seekbar(player)
        let label = timeLabel(in: seekbar)

        seekbar.slider.minimumValue = -10
        seekbar.slider.maximumValue = 10000

        seekbar.slider.value = 0
        seekbar.slider.sendActions(for: .valueChanged)
        #expect(label?.text == "00:00 / --:--")
        #expect(seekbar.slider.accessibilityValue == "00:00 of --:--")

        seekbar.slider.value = 65
        seekbar.slider.sendActions(for: .valueChanged)
        #expect(label?.text == "01:05 / --:--")

        seekbar.slider.value = 3661
        seekbar.slider.sendActions(for: .valueChanged)
        #expect(label?.text == "01:01:01 / --:--")

        seekbar.slider.value = -5
        seekbar.slider.sendActions(for: .valueChanged)
        #expect(label?.text == "--:-- / --:--")

        seekbar.addObserveDuration(nil)
        #expect(seekbar.slider.maximumValue == 0)
        #expect(label?.text == "--:-- / --:--")
    }

    @Test
    func seekbarUpdatePlayerResetsState() {
        let player1 = AVPlayer()
        let player2 = AVPlayer()
        let seekbar = Seekbar(player1)

        seekbar.slider.maximumValue = 120
        seekbar.slider.value = 30
        seekbar.slider.sendActions(for: .valueChanged)
        #expect(timeLabel(in: seekbar)?.text == "00:30 / --:--")

        seekbar.updatePlayer(player1)
        #expect(seekbar.slider.value == 30)

        seekbar.updatePlayer(player2)
        #expect(seekbar.player === player2)
        #expect(seekbar.slider.value == 0)
        #expect(seekbar.slider.maximumValue == 0)
        #expect(timeLabel(in: seekbar)?.text == "--:-- / --:--")
    }

    @Test
    func seekbarPlaybackButtonAccessibilityLabelTracksRate() async {
        let player = AVPlayer()
        let seekbar = Seekbar(player)
        #expect(seekbar.playbackButton.accessibilityLabel == "Play")

        player.play()
        for _ in 0..<20 where seekbar.playbackButton.accessibilityLabel != "Pause" {
            await Task.yield()
        }
        #expect(seekbar.playbackButton.accessibilityLabel == "Pause")

        player.pause()
        for _ in 0..<20 where seekbar.playbackButton.accessibilityLabel != "Play" {
            await Task.yield()
        }
        #expect(seekbar.playbackButton.accessibilityLabel == "Play")
    }

    @Test
    func imagePreviewItemViewControllerZoomScales() {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 1200, height: 1200))
        let largeImage = renderer.image { _ in }

        let vc = ImagePreviewItemViewController(image: largeImage)
        vc.loadViewIfNeeded()

        #expect(vc.scrollView.minimumZoomScale == 1.0)
        #expect(vc.scrollView.zoomScale == 1.0)
        #expect(vc.doubleTapGesture.numberOfTapsRequired == 2)
        #expect(vc.viewForZooming(in: vc.scrollView) === vc.imageView)

        vc.view.frame = CGRect(x: 0, y: 0, width: 300, height: 300)
        vc.view.layoutIfNeeded()
        #expect(abs(vc.scrollView.maximumZoomScale - 4.0) < 0.001)

        vc.scrollView.setZoomScale(2.0, animated: false)
        #expect(abs(vc.scrollView.zoomScale - 2.0) < 0.001)
    }

    @Test
    func playerPreviewItemViewControllerDefaults() {
        let player = AVPlayer()
        let vc = PlayerPreviewItemViewController(player: player)
        vc.loadViewIfNeeded()

        let unavailableView = vc.view.subviews.compactMap { $0 as? UIContentUnavailableView }.first
        #expect(unavailableView != nil)
        #expect(unavailableView?.isHidden == true)
    }

    @Test
    func thumbnailViewControllerLoadsImage() async {
        let expected = UIImage()
        let vc = ThumbnailViewController {
            expected
        }
        vc.loadViewIfNeeded()

        for _ in 0..<20 where vc.thumbnailImageView.image == nil {
            await Task.yield()
        }
        #expect(vc.thumbnailImageView.image === expected)
        #expect(vc.thumbnailImageView.contentMode == .scaleAspectFit)
    }

    @Test
    func thumbnailViewControllerCancelsTaskOnDeinit() async {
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
        #expect(cancelled)
    }
}
