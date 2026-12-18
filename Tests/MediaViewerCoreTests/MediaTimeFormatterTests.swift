import MediaViewerCore
import Testing

@Suite
struct MediaTimeFormatterTests {
    @Test
    func formatsInvalidAndEdgeValues() {
        #expect(MediaTimeFormatter.string(forSeconds: nil) == "--:--")
        #expect(MediaTimeFormatter.string(forSeconds: -1) == "--:--")
        #expect(MediaTimeFormatter.string(forSeconds: .nan) == "--:--")
        #expect(MediaTimeFormatter.string(forSeconds: .infinity) == "--:--")
        #expect(MediaTimeFormatter.string(forSeconds: -.infinity) == "--:--")
    }

    @Test
    func formatsMinuteAndHourDurations() {
        #expect(MediaTimeFormatter.string(forSeconds: 0) == "00:00")
        #expect(MediaTimeFormatter.string(forSeconds: 59) == "00:59")
        #expect(MediaTimeFormatter.string(forSeconds: 65) == "01:05")
        #expect(MediaTimeFormatter.string(forSeconds: 3599) == "59:59")
        #expect(MediaTimeFormatter.string(forSeconds: 3600) == "01:00:00")
        #expect(MediaTimeFormatter.string(forSeconds: 3661) == "01:01:01")
    }
}
