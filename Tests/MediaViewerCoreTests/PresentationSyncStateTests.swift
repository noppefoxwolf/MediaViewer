import Foundation
import MediaViewerCore
import Testing

@Suite
struct PresentationSyncStateTests {
    @Test
    func skipsRedrawWhenItemsAndSelectionAreUnchanged() {
        let id1 = UUID()
        let id2 = UUID()
        var state = PresentationSyncState<UUID>()
        state.recordInitialPresentation(itemIDs: [id1, id2], selectedID: id2)

        let plan = state.planUpdate(itemIDs: [id1, id2], selectedID: id2, identityIndex: 1)
        #expect(plan == PresentationSyncPlan(pagesChanged: false, shouldUpdateIndex: false, targetIndex: 1))
    }

    @Test
    func simultaneousPagesExpansionAndSelectionUpdate() {
        let id1 = UUID()
        let id2 = UUID()
        let id3 = UUID()
        let id4 = UUID()
        var state = PresentationSyncState<UUID>()
        state.recordInitialPresentation(itemIDs: [id1, id2], selectedID: id1)

        let plan = state.planUpdate(itemIDs: [id1, id2, id3, id4], selectedID: id4, identityIndex: 3)
        #expect(plan == PresentationSyncPlan(pagesChanged: true, shouldUpdateIndex: true, targetIndex: 3))
        #expect(state.appliedItemIDs == [id1, id2, id3, id4])
        #expect(state.appliedSelectedItemID == id4)
    }

    @Test
    func prependingItemsRecomputesIndexForSameSelection() {
        let id0 = UUID()
        let id1 = UUID()
        let id2 = UUID()
        var state = PresentationSyncState<UUID>()
        state.recordInitialPresentation(itemIDs: [id1, id2], selectedID: id1)

        let plan = state.planUpdate(itemIDs: [id0, id1, id2], selectedID: id1, identityIndex: 1)
        #expect(plan == PresentationSyncPlan(pagesChanged: true, shouldUpdateIndex: true, targetIndex: 1))
    }

    @Test
    func fallsBackToIDMatchAndZero() {
        let id1 = UUID()
        let id2 = UUID()
        let unknown = UUID()

        #expect(PresentationSyncState.resolveIndex(itemIDs: [id1, id2], selectedID: id2, identityIndex: nil) == 1)
        #expect(PresentationSyncState.resolveIndex(itemIDs: [id1, id2], selectedID: unknown, identityIndex: nil) == 0)
        #expect(PresentationSyncState.resolveIndex(itemIDs: [id1, id2], selectedID: id2, identityIndex: 99) == 1)
    }

    @Test
    func resetClearsAppliedState() {
        let id1 = UUID()
        var state = PresentationSyncState<UUID>()
        state.recordInitialPresentation(itemIDs: [id1], selectedID: id1)
        state.reset()

        #expect(state.appliedItemIDs.isEmpty)
        #expect(state.appliedSelectedItemID == nil)
    }
}
