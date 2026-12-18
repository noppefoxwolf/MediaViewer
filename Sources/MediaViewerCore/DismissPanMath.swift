public struct DismissPanProgress: Sendable, Equatable {
    public let percentComplete: Double
    public let reversed: Bool

    public init(percentComplete: Double, reversed: Bool) {
        self.percentComplete = percentComplete
        self.reversed = reversed
    }
}

public struct DismissPanDecision: Sendable, Equatable {
    public let shouldFinish: Bool
    public let reversed: Bool

    public init(shouldFinish: Bool, reversed: Bool) {
        self.shouldFinish = shouldFinish
        self.reversed = reversed
    }
}

public enum DismissPanMath: Sendable {
    public static func progress(
        translationY: Double,
        containerHeight: Double
    ) -> DismissPanProgress? {
        guard containerHeight > 0 else { return nil }
        let rawPercent = translationY / containerHeight
        let clamped = min(max(abs(rawPercent), 0), 1)
        return DismissPanProgress(
            percentComplete: clamped,
            reversed: rawPercent < 0
        )
    }

    public static func decision(
        translationY: Double,
        velocityY: Double,
        threshold: Double = 60,
        velocityFactor: Double = 0.15
    ) -> DismissPanDecision {
        let projectedTranslationY = translationY + velocityY * velocityFactor
        let sameDirection = (translationY == 0) || ((projectedTranslationY > 0) == (translationY > 0))
        let shouldFinish = sameDirection && abs(projectedTranslationY) > threshold
        return DismissPanDecision(
            shouldFinish: shouldFinish,
            reversed: projectedTranslationY < 0
        )
    }
}
