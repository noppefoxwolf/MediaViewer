public import SwiftUI

public struct DismissMediaViewerAction: Sendable {
    private let action: @MainActor @Sendable () -> Void

    public init(_ action: @escaping @MainActor @Sendable () -> Void = {}) {
        self.action = action
    }

    @MainActor
    public func callAsFunction() {
        action()
    }
}

private struct DismissMediaViewerActionKey: EnvironmentKey {
    static let defaultValue = DismissMediaViewerAction()
}

public extension EnvironmentValues {
    var dismissMediaViewer: DismissMediaViewerAction {
        get { self[DismissMediaViewerActionKey.self] }
        set { self[DismissMediaViewerActionKey.self] = newValue }
    }
}
