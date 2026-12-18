import AVKit

extension AVAsset {
    @MainActor
    func makeThumbnailImage() async -> UIImage? {
        do {
            let duration = try await self.load(.duration)
            guard duration.isNumeric, duration.seconds.isFinite, duration.seconds > 0 else {
                return nil
            }
            let middleTimeSeconds = duration.seconds / 2
            let timescale: CMTimeScale = duration.timescale > 0 ? duration.timescale : 600
            let middleTime = CMTimeMakeWithSeconds(
                middleTimeSeconds,
                preferredTimescale: timescale
            )
            let generator = AVAssetImageGenerator(asset: self)
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: 1024, height: 1024)
            let tolerance = CMTime(seconds: 0.5, preferredTimescale: 600)
            generator.requestedTimeToleranceBefore = tolerance
            generator.requestedTimeToleranceAfter = tolerance
            let (cgImage, _) = try await generator.image(at: middleTime)
            return UIImage(cgImage: cgImage)
        } catch {
            return nil
        }
    }
}
