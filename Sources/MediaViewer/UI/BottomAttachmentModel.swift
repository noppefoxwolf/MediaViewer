import MediaViewerCore
import Observation
import SwiftUI
import UIKit

@Observable
@MainActor
internal final class BottomAttachmentModel {
    private var state = BottomAttachmentState<ObjectIdentifier>()
    var attachmentView: AnyView? = nil
    var itemAttachmentView: AnyView? = nil
    var pageGroup: PageGroupIndicatorState? = nil
    var dismissAction = DismissMediaViewerAction()
    var selectPageAction: (@MainActor (Int) -> Void)? = nil

    var attachmentID: String? {
        state.attachmentID
    }

    var isHidden: Bool {
        state.isHidden
    }

    var hasVisibleAttachments: Bool {
        state.hasVisibleAttachments
    }

    func setAttachment(_ attachment: PreviewAttachment?, pageGroup: PageGroupIndicatorState? = nil) {
        self.pageGroup = pageGroup
        guard state.updatePageAttachment(id: attachment?.id) else {
            return
        }
        attachmentView = attachment?.makeView()
    }

    func setItemAttachment(_ view: AnyView?, ownerID: ObjectIdentifier? = nil, animated: Bool) {
        updateState(animated: animated) {
            state.setItemAttachment(present: view != nil, ownerID: ownerID)
            itemAttachmentView = view
        }
    }

    func clearItemAttachment(ownerID: ObjectIdentifier? = nil, animated: Bool) {
        updateState(animated: animated) {
            guard state.clearItemAttachment(ownerID: ownerID) else { return }
            itemAttachmentView = nil
        }
    }

    func setHidden(_ hidden: Bool, animated: Bool) {
        updateState(animated: animated) {
            state.isHidden = hidden
        }
    }

    private func updateState(animated: Bool, _ updates: () -> Void) {
        if animated {
            withAnimation(.easeInOut(duration: UINavigationController.hideShowBarDuration)) {
                updates()
            }
        } else {
            updates()
        }
    }
}
