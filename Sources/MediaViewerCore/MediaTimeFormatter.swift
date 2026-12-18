import Foundation

public enum MediaTimeFormatter: Sendable {
    public static func string(forSeconds seconds: Double?) -> String {
        guard let seconds, seconds.isFinite, seconds >= 0 else {
            return "--:--"
        }
        let totalSeconds = Int(seconds)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let remainingSeconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, remainingSeconds)
        }
        return String(format: "%02d:%02d", minutes, remainingSeconds)
    }
}
