import MediaViewer
import SwiftUI
import UIKit

public extension PreviewAttachment {
    init<ID: Hashable & Sendable, Content: View>(
        id: ID = UUID(),
        @ViewBuilder content: @escaping @MainActor @Sendable () -> Content
    ) {
        self.init(id: id) {
            let hostingController = UIHostingController(rootView: content())
            hostingController.sizingOptions = .intrinsicContentSize
            hostingController.view.backgroundColor = .clear
            return hostingController
        }
    }
}
