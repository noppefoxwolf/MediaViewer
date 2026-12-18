import MediaViewerCore
import Testing

@Suite
struct PageIndexMathTests {
    @Test
    func validIndexChecks() {
        #expect(!PageIndexMath.isValidIndex(0, count: 0))
        #expect(!PageIndexMath.isValidIndex(-1, count: 3))
        #expect(PageIndexMath.isValidIndex(0, count: 3))
        #expect(PageIndexMath.isValidIndex(2, count: 3))
        #expect(!PageIndexMath.isValidIndex(3, count: 3))
    }

    @Test
    func clampingHandlesEmptyAndOutOfBounds() {
        #expect(PageIndexMath.clampedIndex(0, count: 0) == 0)
        #expect(PageIndexMath.clampedIndex(5, count: 0) == 0)
        #expect(PageIndexMath.clampedIndex(-3, count: 4) == 0)
        #expect(PageIndexMath.clampedIndex(2, count: 4) == 2)
        #expect(PageIndexMath.clampedIndex(9, count: 4) == 3)
    }

    @Test
    func beforeAndAfterIndices() {
        #expect(PageIndexMath.beforeIndex(from: 0, count: 3) == nil)
        #expect(PageIndexMath.beforeIndex(from: 1, count: 3) == 0)
        #expect(PageIndexMath.beforeIndex(from: 2, count: 3) == 1)

        #expect(PageIndexMath.afterIndex(from: 0, count: 3) == 1)
        #expect(PageIndexMath.afterIndex(from: 1, count: 3) == 2)
        #expect(PageIndexMath.afterIndex(from: 2, count: 3) == nil)
        #expect(PageIndexMath.afterIndex(from: 0, count: 0) == nil)
    }
}
