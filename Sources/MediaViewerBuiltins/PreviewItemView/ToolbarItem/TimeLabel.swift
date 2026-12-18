import CoreMedia
import MediaViewerCore
import UIKit

internal enum SeekbarTimeFormatter: Sendable {
    static func string(for time: CMTime?) -> String {
        guard let time, time.isNumeric else {
            return MediaTimeFormatter.string(forSeconds: nil)
        }
        return MediaTimeFormatter.string(forSeconds: time.seconds)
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
