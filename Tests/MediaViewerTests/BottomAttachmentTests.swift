import MediaViewerCore
import SwiftUI
import Testing
@testable import MediaViewer

@MainActor
private final class TestCounter {
    var value = 0
}

@Suite
@MainActor
struct BottomAttachmentTests {
    @Test
    func sharedAttachmentIDReusesExistingView() {
        let model = BottomAttachmentModel()
        let counter = TestCounter()

        let first = PreviewAttachment(id: "shared-id") {
            counter.value += 1
            return Text("First")
        }
        let second = PreviewAttachment(id: "shared-id") {
            counter.value += 1
            return Text("Second")
        }

        model.setAttachment(first)
        #expect(counter.value == 1)
        #expect(model.attachmentID == "shared-id")
        #expect(model.attachmentView != nil)
        #expect(model.hasVisibleAttachments)

        model.setAttachment(second)
        #expect(counter.value == 1)
        #expect(model.attachmentID == "shared-id")
    }

    @Test
    func switchingAttachmentIDAndNilAttachment() {
        let model = BottomAttachmentModel()
        let counter = TestCounter()

        let a = PreviewAttachment(id: "id-a") {
            counter.value += 1
            return Text("A")
        }
        let b = PreviewAttachment(id: "id-b") {
            counter.value += 1
            return Text("B")
        }

        model.setAttachment(a)
        model.setAttachment(b)
        #expect(counter.value == 2)
        #expect(model.attachmentID == "id-b")
        #expect(model.attachmentView != nil)
        #expect(model.hasVisibleAttachments)

        model.setAttachment(nil)
        #expect(model.attachmentID == nil)
        #expect(model.attachmentView == nil)
        #expect(!model.hasVisibleAttachments)
    }

    @Test
    func isHiddenToggle() {
        let model = BottomAttachmentModel()
        #expect(!model.isHidden)

        model.setHidden(true, animated: false)
        #expect(model.isHidden)

        model.setHidden(false, animated: false)
        #expect(!model.isHidden)
    }

    @Test
    func ownerScopedClearingVsForceClearing() {
        let model = BottomAttachmentModel()
        let ownerA = NSObject()
        let ownerB = NSObject()

        model.setItemAttachment(AnyView(Text("Item A")), ownerID: ObjectIdentifier(ownerA), animated: false)
        #expect(model.itemAttachmentView != nil)
        #expect(model.hasVisibleAttachments)

        model.clearItemAttachment(ownerID: ObjectIdentifier(ownerB), animated: false)
        #expect(model.itemAttachmentView != nil)

        model.clearItemAttachment(ownerID: ObjectIdentifier(ownerA), animated: false)
        #expect(model.itemAttachmentView == nil)
        #expect(!model.hasVisibleAttachments)

        model.setItemAttachment(AnyView(Text("Item A2")), ownerID: ObjectIdentifier(ownerA), animated: false)
        model.clearItemAttachment(ownerID: nil, animated: false)
        #expect(model.itemAttachmentView == nil)
    }

    @Test
    func dismissMediaViewerActionInvocationAndDefault() {
        let defaultAction = DismissMediaViewerAction()
        defaultAction()

        let counter = TestCounter()
        let customAction = DismissMediaViewerAction {
            counter.value += 1
        }
        customAction()
        #expect(counter.value == 1)
    }

    @Test
    func sharedAttachmentUpdatesPageGroupWithoutRebuildingView() {
        let model = BottomAttachmentModel()
        let counter = TestCounter()

        let shared = PreviewAttachment(id: "group-1") {
            counter.value += 1
            return Text("Shared")
        }

        let firstGroup = PageGroupIndicatorState(groupID: "group-1", startIndex: 0, count: 3, currentOffset: 0)
        let secondGroup = PageGroupIndicatorState(groupID: "group-1", startIndex: 0, count: 3, currentOffset: 1)

        model.setAttachment(shared, pageGroup: firstGroup)
        #expect(counter.value == 1)
        #expect(model.pageGroup == firstGroup)

        model.setAttachment(shared, pageGroup: secondGroup)
        #expect(counter.value == 1)
        #expect(model.pageGroup == secondGroup)

        model.setAttachment(nil, pageGroup: nil)
        #expect(model.pageGroup == nil)
    }
}
