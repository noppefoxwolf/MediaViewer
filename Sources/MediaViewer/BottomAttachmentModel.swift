import Observation
import SwiftUI
import UIKit

@Observable
@MainActor
internal final class BottomAttachmentModel {
    var attachmentID: String? = nil
    var attachmentView: AnyView? = nil
    var itemAttachmentView: AnyView? = nil
    var isHidden: Bool = false
    var dismissAction = DismissMediaViewerAction()
    private var itemAttachmentOwnerID: ObjectIdentifier? = nil

    var hasVisibleAttachments: Bool {
        attachmentView != nil || itemAttachmentView != nil
    }

    func setAttachment(_ attachment: PreviewAttachment?) {
        if attachmentID == attachment?.id {
            return
        }
        attachmentID = attachment?.id
        attachmentView = attachment?.makeView()
    }

    func setItemAttachment(_ view: AnyView?, ownerID: ObjectIdentifier? = nil, animated: Bool) {
        itemAttachmentOwnerID = view != nil ? ownerID : nil
        updateState(animated: animated) {
            itemAttachmentView = view
        }
    }

    func clearItemAttachment(ownerID: ObjectIdentifier? = nil, animated: Bool) {
        if let ownerID, itemAttachmentOwnerID != ownerID {
            return
        }
        setItemAttachment(nil, ownerID: nil, animated: animated)
    }

    func setHidden(_ hidden: Bool, animated: Bool) {
        updateState(animated: animated) {
            isHidden = hidden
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
