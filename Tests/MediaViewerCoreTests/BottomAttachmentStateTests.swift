import MediaViewerCore
import Testing

@Suite
struct BottomAttachmentStateTests {
    @Test
    func sharedAttachmentIDSkipsRebuild() {
        var state = BottomAttachmentState<String>()
        #expect(!state.hasVisibleAttachments)

        let firstChanged = state.updatePageAttachment(id: "post-1")
        #expect(firstChanged)
        #expect(state.attachmentID == "post-1")
        #expect(state.hasVisibleAttachments)

        let sameIDChanged = state.updatePageAttachment(id: "post-1")
        #expect(!sameIDChanged)

        let nextIDChanged = state.updatePageAttachment(id: "post-2")
        #expect(nextIDChanged)
        #expect(state.attachmentID == "post-2")

        let clearedChanged = state.updatePageAttachment(id: nil)
        #expect(clearedChanged)
        #expect(!state.hasVisibleAttachments)
    }

    @Test
    func ownerScopedClearingVsForceClearing() {
        var state = BottomAttachmentState<String>()
        state.setItemAttachment(present: true, ownerID: "page-a")
        #expect(state.hasVisibleAttachments)
        #expect(state.itemAttachmentOwnerID == "page-a")

        let clearedByOther = state.clearItemAttachment(ownerID: "page-b")
        #expect(!clearedByOther)
        #expect(state.hasItemAttachment)

        let clearedByOwner = state.clearItemAttachment(ownerID: "page-a")
        #expect(clearedByOwner)
        #expect(!state.hasItemAttachment)
        #expect(!state.hasVisibleAttachments)

        state.setItemAttachment(present: true, ownerID: "page-a")
        let forceCleared = state.clearItemAttachment(ownerID: nil)
        #expect(forceCleared)
        #expect(!state.hasItemAttachment)
    }
}
