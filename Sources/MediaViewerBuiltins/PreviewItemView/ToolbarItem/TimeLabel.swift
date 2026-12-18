import CoreMedia
import UIKit

internal enum SeekbarTimeFormatter: Sendable {
    static func string(for time: CMTime?) -> String {
        guard let time, time.isNumeric, time.seconds.isFinite, time.seconds >= 0 else {
            return "--:--"
        }
        let totalSeconds = Int(time.seconds)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

internal final class TimeLabel: UILabel {
    var currentTime: CMTime? = nil {
        didSet { update() }
    }

    var duration: CMTime? = nil {
        didSet { update() }
    }

    init() {
        super.init(frame: .null)
        font = .monospacedDigitSystemFont(ofSize: 14, weight: .medium)
        textColor = .white
        isAccessibilityElement = false
        update()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update() {
        let currentTimeText = SeekbarTimeFormatter.string(for: currentTime)
        let durationText = SeekbarTimeFormatter.string(for: duration)
        self.text = "\(currentTimeText) / \(durationText)"
        self.accessibilityValue = "\(currentTimeText) of \(durationText)"
    }
}
