public import UIKit

public struct PreviewAttachment: Sendable {
    public typealias ViewControllerProvider = @MainActor @Sendable () -> UIViewController

    internal let id: AnySendableHashable
    private let viewControllerProvider: ViewControllerProvider

    public init<ID: Hashable & Sendable>(
        id: ID = UUID(),
        viewControllerProvider: @escaping ViewControllerProvider
    ) {
        self.id = AnySendableHashable(id)
        self.viewControllerProvider = viewControllerProvider
    }

    @MainActor
    public func makeViewController() -> UIViewController {
        viewControllerProvider()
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
