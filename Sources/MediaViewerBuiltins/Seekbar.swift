public import AVKit
import Combine
public import UIKit

public final class Seekbar: UIControl {
    private(set) var player: AVPlayer
    let playbackButton = UIButton(configuration: .playback())
    private let timeLabel = TimeLabel()
    let slider = UISlider()
    private var timeObserver: Any? = nil
    private var durationObserver: AnyCancellable? = nil
    private var playbackObserver: AnyCancellable? = nil
    private var cancellables: Set<AnyCancellable> = []
    private var isScrubbing: Bool = false
    private var wasPlayingBeforeScrub: Bool = false
    private var scrubGeneration: Int = 0

    public convenience init(player: AVPlayer) {
        self.init(player)
    }

    public init(_ player: AVPlayer) {
        self.player = player
        super.init(frame: .zero)

        let stackView = UIStackView(arrangedSubviews: [
            playbackButton,
            slider,
            timeLabel
        ])
        stackView.axis = .horizontal
        stackView.spacing = UIStackView.spacingUseSystem

        stackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stackView)
        NSLayoutConstraint.activate([
            playbackButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),
            stackView.topAnchor.constraint(equalTo: topAnchor),
            bottomAnchor.constraint(equalTo: stackView.bottomAnchor),
            stackView.leftAnchor.constraint(equalTo: leftAnchor),
            rightAnchor.constraint(equalTo: stackView.rightAnchor),
        ])

        playbackButton.accessibilityLabel = "Play"
        playbackButton.addAction(UIAction { [weak self] _ in
            self?.onTapPlaybackButton()
        }, for: .primaryActionTriggered)

        slider.tintColor = .white
        slider.accessibilityLabel = "Seek position"
        if #available(iOS 26.0, visionOS 26.0, *) {
            slider.sliderStyle = .thumbless
        }

        slider.addAction(UIAction { [weak self] _ in
            self?.beginScrubbing()
        }, for: .touchDown)

        slider.addAction(UIAction { [weak self] _ in
            self?.scrubChanged()
        }, for: .valueChanged)

        let endScrubAction = UIAction { [weak self] _ in
            self?.endScrubbing()
        }
        slider.addAction(endScrubAction, for: .touchUpInside)
        slider.addAction(endScrubAction, for: .touchUpOutside)
        slider.addAction(endScrubAction, for: .touchCancel)

        syncState(from: player)
        bindPlayerObservers()
    }

    public func updatePlayer(_ newPlayer: AVPlayer) {
        guard player !== newPlayer else { return }
        removeObserveTime()
        durationObserver = nil
        playbackObserver = nil
        cancellables.removeAll()
        scrubGeneration &+= 1
        isScrubbing = false
        wasPlayingBeforeScrub = false

        player = newPlayer
        syncState(from: newPlayer)
        bindPlayerObservers()
        if superview != nil {
            addObserveTime()
        }
    }

    private func syncState(from player: AVPlayer) {
        if let duration = player.currentItem?.duration,
           duration.isNumeric,
           duration.seconds.isFinite,
           duration.seconds >= 0 {
            slider.maximumValue = Float(duration.seconds)
            timeLabel.duration = duration
        } else {
            slider.maximumValue = 0
            timeLabel.duration = nil
        }

        let currentTime = player.currentTime()
        if player.currentItem != nil,
           currentTime.isNumeric,
           currentTime.seconds.isFinite,
           currentTime.seconds >= 0 {
            slider.setValue(Float(currentTime.seconds), animated: false)
            timeLabel.currentTime = currentTime
        } else {
            slider.setValue(0, animated: false)
            timeLabel.currentTime = nil
        }

        slider.accessibilityValue = timeLabel.accessibilityValue
    }

    private func bindPlayerObservers() {
        addObservePlayback()

        player.publisher(for: \.currentItem)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] currentItem in
                self?.addObserveDuration(currentItem)
            }.store(in: &cancellables)
    }

    public override func didMoveToSuperview() {
        super.didMoveToSuperview()
        if superview != nil {
            addObserveTime()
        } else {
            removeObserveTime()
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    private func beginScrubbing() {
        scrubGeneration &+= 1
        isScrubbing = true
        wasPlayingBeforeScrub = !player.isPaused
        player.pause()
    }

    private func scrubChanged() {
        let time = CMTime(seconds: Double(slider.value), preferredTimescale: 600)
        timeLabel.currentTime = time
        slider.accessibilityValue = timeLabel.accessibilityValue
        player.currentItem?.cancelPendingSeeks()

        if !isScrubbing {
            // Handle non-touch valueChanged events (e.g. VoiceOver accessibility increment/decrement).
            scrubGeneration &+= 1
            let generation = scrubGeneration
            isScrubbing = true
            player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, self.scrubGeneration == generation, !self.slider.isTracking else { return }
                    self.isScrubbing = false
                }
            }
        } else {
            player.seek(to: time)
        }
    }

    private func endScrubbing() {
        scrubGeneration &+= 1
        let generation = scrubGeneration
        let time = CMTime(seconds: Double(slider.value), preferredTimescale: 600)
        let shouldResume = wasPlayingBeforeScrub
        player.currentItem?.cancelPendingSeeks()
        player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] finished in
            Task { @MainActor [weak self] in
                guard let self, self.scrubGeneration == generation, !self.slider.isTracking else { return }
                self.isScrubbing = false
                if finished, shouldResume, self.superview != nil {
                    self.player.play()
                }
            }
        }
    }

    func onTapPlaybackButton() {
        if player.isPaused {
            player.play()
        } else {
            player.pause()
        }
    }

    func addObservePlayback() {
        playbackObserver = player.publisher(for: \.rate)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] rate in
                let paused = rate == 0
                self?.playbackButton.configuration = .playback(paused: paused)
                self?.playbackButton.accessibilityLabel = paused ? "Play" : "Pause"
            }
    }

    func addObserveDuration(_ item: AVPlayerItem?) {
        if let item {
            durationObserver = item.publisher(for: \.duration)
                .receive(on: DispatchQueue.main)
                .sink { [weak self] time in
                    guard let self else { return }
                    if time.isNumeric, time.seconds.isFinite, time.seconds >= 0 {
                        self.slider.maximumValue = Float(time.seconds)
                        self.timeLabel.duration = time
                    } else {
                        self.slider.maximumValue = 0
                        self.timeLabel.duration = nil
                    }
                    self.slider.accessibilityValue = self.timeLabel.accessibilityValue
                }
        } else {
            durationObserver = nil
            slider.maximumValue = 0
            timeLabel.duration = nil
            slider.accessibilityValue = timeLabel.accessibilityValue
        }
    }

    func addObserveTime() {
        removeObserveTime()
        let interval = CMTime(
            seconds: CATransaction.animationDuration(),
            preferredTimescale: 600
        )
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: interval,
            queue: DispatchQueue.main,
            using: { [weak self] time in
                MainActor.assumeIsolated {
                    guard let self, !self.isScrubbing, !self.slider.isTracking else { return }
                    if time.isNumeric, time.seconds.isFinite, time.seconds >= 0 {
                        self.slider.setValue(Float(time.seconds), animated: false)
                        self.timeLabel.currentTime = time
                        self.slider.accessibilityValue = self.timeLabel.accessibilityValue
                    }
                }
            }
        )
    }

    func removeObserveTime() {
        guard let timeObserver else { return }
        player.removeTimeObserver(timeObserver)
        self.timeObserver = nil
    }
}

extension UIButton.Configuration {
    static func playback(paused: Bool = true) -> UIButton.Configuration {
        var configuration = UIButton.Configuration.plain()
        configuration.baseForegroundColor = .white
        configuration.image = paused ? UIImage(systemName: "play.fill") : UIImage(systemName: "pause.fill")
        return configuration
    }
}

extension AVPlayer {
    var isPaused: Bool { rate == 0 }
}
