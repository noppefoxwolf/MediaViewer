public enum PageIndexMath: Sendable {
    public static func isValidIndex(_ index: Int, count: Int) -> Bool {
        index >= 0 && index < count
    }

    public static func clampedIndex(_ index: Int, count: Int) -> Int {
        guard count > 0 else { return 0 }
        return min(max(index, 0), count - 1)
    }

    public static func beforeIndex(from index: Int, count: Int) -> Int? {
        let candidate = index - 1
        return isValidIndex(candidate, count: count) ? candidate : nil
    }

    public static func afterIndex(from index: Int, count: Int) -> Int? {
        let candidate = index + 1
        return isValidIndex(candidate, count: count) ? candidate : nil
    }
}
