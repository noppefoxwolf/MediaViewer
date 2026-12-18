public import SwiftUI

public struct PreviewAttachment: Sendable {
    public typealias ContentProvider = @MainActor @Sendable () -> AnyView

    internal let id: String
    private let contentProvider: ContentProvider

    public init<Content: View>(
        id: String = UUID().uuidString,
        @ViewBuilder content: @escaping @MainActor @Sendable () -> Content
    ) {
        self.id = id
        self.contentProvider = { AnyView(content()) }
    }

    @MainActor
    public func makeView() -> AnyView {
        contentProvider()
    }
}
