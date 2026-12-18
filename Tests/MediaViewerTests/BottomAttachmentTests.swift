import SwiftUI
import XCTest
@testable import MediaViewer

@MainActor
private final class TestCounter {
    var value = 0
}

@MainActor
final class BottomAttachmentTests: XCTestCase {
    func testSharedAttachmentIDReusesExistingView() {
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
        XCTAssertEqual(counter.value, 1)
        XCTAssertEqual(model.attachmentID, "shared-id")
        XCTAssertNotNil(model.attachmentView)
        XCTAssertTrue(model.hasVisibleAttachments)

        model.setAttachment(second)
        XCTAssertEqual(counter.value, 1)
        XCTAssertEqual(model.attachmentID, "shared-id")
    }

    func testSwitchingAttachmentIDAndNilAttachment() {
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
        XCTAssertEqual(counter.value, 2)
        XCTAssertEqual(model.attachmentID, "id-b")
        XCTAssertNotNil(model.attachmentView)
        XCTAssertTrue(model.hasVisibleAttachments)

        model.setAttachment(nil)
        XCTAssertNil(model.attachmentID)
        XCTAssertNil(model.attachmentView)
        XCTAssertFalse(model.hasVisibleAttachments)
    }

    func testIsHiddenToggle() {
        let model = BottomAttachmentModel()
        XCTAssertFalse(model.isHidden)

        model.setHidden(true, animated: false)
        XCTAssertTrue(model.isHidden)

        model.setHidden(false, animated: false)
        XCTAssertFalse(model.isHidden)
    }

    func testOwnerScopedClearingVsForceClearing() {
        let model = BottomAttachmentModel()
        let ownerA = NSObject()
        let ownerB = NSObject()

        model.setItemAttachment(AnyView(Text("Item A")), ownerID: ObjectIdentifier(ownerA), animated: false)
        XCTAssertNotNil(model.itemAttachmentView)
        XCTAssertTrue(model.hasVisibleAttachments)

        model.clearItemAttachment(ownerID: ObjectIdentifier(ownerB), animated: false)
        XCTAssertNotNil(model.itemAttachmentView)

        model.clearItemAttachment(ownerID: ObjectIdentifier(ownerA), animated: false)
        XCTAssertNil(model.itemAttachmentView)
        XCTAssertFalse(model.hasVisibleAttachments)

        model.setItemAttachment(AnyView(Text("Item A2")), ownerID: ObjectIdentifier(ownerA), animated: false)
        model.clearItemAttachment(ownerID: nil, animated: false)
        XCTAssertNil(model.itemAttachmentView)
    }

    func testDismissMediaViewerActionInvocationAndDefault() {
        let defaultAction = DismissMediaViewerAction()
        defaultAction()

        let counter = TestCounter()
        let customAction = DismissMediaViewerAction {
            counter.value += 1
        }
        customAction()
        XCTAssertEqual(counter.value, 1)
    }
}
