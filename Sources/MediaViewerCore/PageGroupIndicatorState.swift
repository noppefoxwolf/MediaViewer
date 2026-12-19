public struct PageGroupIndicatorState: Sendable, Equatable {
    public let groupID: String
    public let startIndex: Int
    public let count: Int
    public let currentOffset: Int

    public init(groupID: String, startIndex: Int, count: Int, currentOffset: Int) {
        self.groupID = groupID
        self.startIndex = startIndex
        self.count = count
        self.currentOffset = currentOffset
    }

    public func pageIndex(forOffset offset: Int) -> Int? {
        guard offset >= 0 && offset < count else { return nil }
        return startIndex + offset
    }

    public static func resolve(
        attachmentIDs: [String?],
        currentIndex: Int
    ) -> PageGroupIndicatorState? {
        guard PageIndexMath.isValidIndex(currentIndex, count: attachmentIDs.count),
              let currentID = attachmentIDs[currentIndex] else {
            return nil
        }

        var start = currentIndex
        while start > 0 && attachmentIDs[start - 1] == currentID {
            start -= 1
        }

        var end = currentIndex
        while end + 1 < attachmentIDs.count && attachmentIDs[end + 1] == currentID {
            end += 1
        }

        let count = end - start + 1
        guard count > 1 else {
            return nil
        }

        return PageGroupIndicatorState(
            groupID: currentID,
            startIndex: start,
            count: count,
            currentOffset: currentIndex - start
        )
    }
}
