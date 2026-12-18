public import SwiftUI

public struct PreviewAttachment: Sendable {
    public typealias ContentProvider = @MainActor @Sendable () -> AnyView

    internal let id: AnySendableHashable
    private let contentProvider: ContentProvider

    public init<ID: Hashable & Sendable, Content: View>(
        id: ID = UUID(),
        @ViewBuilder content: @escaping @MainActor @Sendable () -> Content
    ) {
        self.id = AnySendableHashable(id)
        self.contentProvider = { AnyView(content()) }
    }

    @MainActor
    public func makeView() -> AnyView {
        contentProvider()
    }
}

internal struct AnySendableHashable: Hashable, Sendable {
    private let base: any Hashable & Sendable
    private let equals: @Sendable (any Hashable & Sendable) -> Bool
    private let hashInto: @Sendable (inout Hasher) -> Void

    init<T: Hashable & Sendable>(_ base: T) {
        self.base = base
        self.equals = { other in (other as? T) == base }
        self.hashInto = { hasher in base.hash(into: &hasher) }
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.equals(rhs.base)
    }

    func hash(into hasher: inout Hasher) {
        hashInto(&hasher)
    }
}
