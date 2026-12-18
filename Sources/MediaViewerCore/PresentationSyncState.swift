public struct PresentationSyncPlan: Sendable, Equatable {
    public let pagesChanged: Bool
    public let shouldUpdateIndex: Bool
    public let targetIndex: Int

    public init(pagesChanged: Bool, shouldUpdateIndex: Bool, targetIndex: Int) {
        self.pagesChanged = pagesChanged
        self.shouldUpdateIndex = shouldUpdateIndex
        self.targetIndex = targetIndex
    }
}

public struct PresentationSyncState<ID: Hashable & Sendable>: Sendable, Equatable {
    public private(set) var appliedItemIDs: [ID] = []
    public private(set) var appliedSelectedItemID: ID? = nil

    public init() {}

    public static func resolveIndex(
        itemIDs: [ID],
        selectedID: ID,
        identityIndex: Int? = nil
    ) -> Int {
        if let identityIndex, PageIndexMath.isValidIndex(identityIndex, count: itemIDs.count) {
            return identityIndex
        }
        return itemIDs.firstIndex(of: selectedID) ?? 0
    }

    public mutating func recordInitialPresentation(itemIDs: [ID], selectedID: ID) {
        appliedItemIDs = itemIDs
        appliedSelectedItemID = selectedID
    }

    public mutating func planUpdate(
        itemIDs: [ID],
        selectedID: ID,
        identityIndex: Int? = nil
    ) -> PresentationSyncPlan {
        let targetIndex = Self.resolveIndex(
            itemIDs: itemIDs,
            selectedID: selectedID,
            identityIndex: identityIndex
        )
        let pagesChanged = itemIDs != appliedItemIDs
        let selectionChanged = selectedID != appliedSelectedItemID
        let shouldUpdateIndex = pagesChanged || selectionChanged

        if pagesChanged {
            appliedItemIDs = itemIDs
        }
        if shouldUpdateIndex {
            appliedSelectedItemID = selectedID
        }

        return PresentationSyncPlan(
            pagesChanged: pagesChanged,
            shouldUpdateIndex: shouldUpdateIndex,
            targetIndex: targetIndex
        )
    }

    public mutating func reset() {
        appliedItemIDs = []
        appliedSelectedItemID = nil
    }
}
