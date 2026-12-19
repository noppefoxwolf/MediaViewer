import MediaViewerCore
import Testing

@Suite
struct PageGroupIndicatorStateTests {
    @Test
    func resolvesContiguousGroup() {
        let ids: [String?] = ["g1", "g1", "g1", "other", nil, "g1", "g1"]

        let first = PageGroupIndicatorState.resolve(attachmentIDs: ids, currentIndex: 0)
        #expect(first == PageGroupIndicatorState(groupID: "g1", startIndex: 0, count: 3, currentOffset: 0))
        #expect(first?.pageIndex(forOffset: 2) == 2)
        #expect(first?.pageIndex(forOffset: 3) == nil)
        #expect(first?.pageIndex(forOffset: -1) == nil)

        let middle = PageGroupIndicatorState.resolve(attachmentIDs: ids, currentIndex: 1)
        #expect(middle == PageGroupIndicatorState(groupID: "g1", startIndex: 0, count: 3, currentOffset: 1))

        let secondRun = PageGroupIndicatorState.resolve(attachmentIDs: ids, currentIndex: 6)
        #expect(secondRun == PageGroupIndicatorState(groupID: "g1", startIndex: 5, count: 2, currentOffset: 1))
        #expect(secondRun?.pageIndex(forOffset: 0) == 5)
        #expect(secondRun?.pageIndex(forOffset: 1) == 6)
    }

    @Test
    func returnsNilForSingleNilOrOutOfBounds() {
        let ids: [String?] = ["g1", "g1", "single", nil]

        #expect(PageGroupIndicatorState.resolve(attachmentIDs: ids, currentIndex: 2) == nil)
        #expect(PageGroupIndicatorState.resolve(attachmentIDs: ids, currentIndex: 3) == nil)
        #expect(PageGroupIndicatorState.resolve(attachmentIDs: ids, currentIndex: -1) == nil)
        #expect(PageGroupIndicatorState.resolve(attachmentIDs: ids, currentIndex: 4) == nil)
        #expect(PageGroupIndicatorState.resolve(attachmentIDs: [], currentIndex: 0) == nil)
    }
}
