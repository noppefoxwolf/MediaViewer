import MediaViewerCore
import Testing

@Suite
struct DismissPanMathTests {
    @Test
    func progressCalculationAndClamping() throws {
        #expect(DismissPanMath.progress(translationY: 100, containerHeight: 0) == nil)
        #expect(DismissPanMath.progress(translationY: 100, containerHeight: -50) == nil)

        let downward = try #require(DismissPanMath.progress(translationY: 200, containerHeight: 800))
        #expect(downward.percentComplete == 0.25)
        #expect(!downward.reversed)

        let upward = try #require(DismissPanMath.progress(translationY: -400, containerHeight: 800))
        #expect(upward.percentComplete == 0.5)
        #expect(upward.reversed)

        let clamped = try #require(DismissPanMath.progress(translationY: 1200, containerHeight: 800))
        #expect(clamped.percentComplete == 1.0)
        #expect(!clamped.reversed)
    }

    @Test
    func decisionRespectsThresholdVelocityAndDirection() {
        let slowShort = DismissPanMath.decision(translationY: 30, velocityY: 50)
        #expect(!slowShort.shouldFinish)

        let fastDownwardFlick = DismissPanMath.decision(translationY: 20, velocityY: 500)
        #expect(fastDownwardFlick.shouldFinish)
        #expect(!fastDownwardFlick.reversed)

        let fastUpwardFlick = DismissPanMath.decision(translationY: -20, velocityY: -500)
        #expect(fastUpwardFlick.shouldFinish)
        #expect(fastUpwardFlick.reversed)

        // Dragged downward slightly then flicked back upward to cancel -> must not dismiss
        let cancelFlick = DismissPanMath.decision(translationY: 40, velocityY: -1000)
        #expect(!cancelFlick.shouldFinish)
    }
}
