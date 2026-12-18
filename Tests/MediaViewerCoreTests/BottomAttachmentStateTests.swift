import MediaViewerCore
import Testing

@Suite
struct BottomAttachmentStateTests {
    @Test
    func sharedAttachmentIDSkipsRebuild() {
        var state = BottomAttachmentState<String>()
        #expect(!state.hasVisibleAttachments)

        #expect(state.updatePageAttachment(id: "post-1"))
        #expect(state.attachmentID == "post-1")
        #expect(state.hasVisibleAttachments)

        #expect(!state.updatePageAttachment(id: "post-1"))
        #expect(state.updatePageAttachment(id: "post-2"))
        #expect(state.attachmentID == "post-2")

        #expect(state.updatePageAttachment(id: nil))
        #expect(!state.hasVisibleAttachments)
    }

    @Test
    func ownerScopedClearingVsForceClearing() {
        var state = BottomAttachmentState<String>()
        state.setItemAttachment(present: true, ownerID: "page-a")
        #expect(state.hasVisibleAttachments)
        #expect(state.itemAttachmentOwnerID == "page-a")

        #expect(!state.clearItemAttachment(ownerID: "page-b"))
        #expect(state.hasItemAttachment)

        #expect(state.clearItemAttachment(ownerID: "page-a"))
        #expect(!state.hasItemAttachment)
        #expect(!state.hasVisibleAttachments)

        state.setItemAttachment(present: true, ownerID: "page-a")
        #expect(state.clearItemAttachment(ownerID: nil))
        #expect(!state.hasItemAttachment)
    }
}
