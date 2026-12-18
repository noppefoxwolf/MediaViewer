public struct BottomAttachmentState<OwnerID: Equatable & Sendable>: Sendable, Equatable {
    public private(set) var attachmentID: String? = nil
    public private(set) var hasPageAttachment: Bool = false
    public private(set) var hasItemAttachment: Bool = false
    public private(set) var itemAttachmentOwnerID: OwnerID? = nil
    public var isHidden: Bool = false

    public init() {}

    public var hasVisibleAttachments: Bool {
        hasPageAttachment || hasItemAttachment
    }

    public mutating func updatePageAttachment(id: String?) -> Bool {
        if attachmentID == id {
            return false
        }
        attachmentID = id
        hasPageAttachment = id != nil
        return true
    }

    public mutating func setItemAttachment(present: Bool, ownerID: OwnerID?) {
        hasItemAttachment = present
        itemAttachmentOwnerID = present ? ownerID : nil
    }

    public mutating func clearItemAttachment(ownerID: OwnerID?) -> Bool {
        if let ownerID, itemAttachmentOwnerID != ownerID {
            return false
        }
        setItemAttachment(present: false, ownerID: nil)
        return true
    }
}
