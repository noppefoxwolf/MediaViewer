public import UIKit

public final class PreviewPage: Sendable, Identifiable {
    public let id: UUID
    
    public typealias ViewControllerProvider = @MainActor @Sendable () async -> UIViewController
    public typealias ThumbnailViewControllerProvider = @MainActor @Sendable () -> UIViewController?
    public typealias ActivityProvider = @MainActor @Sendable () -> (any UIActivityItemsConfigurationReading)?
    
    public let attachment: PreviewAttachment?
    
    private let viewControllerProvider: ViewControllerProvider
    private let thumbnailViewControllerProvider: ThumbnailViewControllerProvider?
    private let activityProvider: ActivityProvider?
    
    public init(
        id: UUID = UUID(),
        viewControllerProvider: @escaping ViewControllerProvider,
        thumbnailViewControllerProvider: ThumbnailViewControllerProvider? = nil,
        activityProvider: ActivityProvider? = nil,
        attachment: PreviewAttachment? = nil
    ) {
        self.id = id
        self.viewControllerProvider = viewControllerProvider
        self.thumbnailViewControllerProvider = thumbnailViewControllerProvider
        self.activityProvider = activityProvider
        self.attachment = attachment
    }
    
    @MainActor
    public func makeViewController() async -> UIViewController {
        await viewControllerProvider()
    }
    
    @MainActor
    public func makeThumbnailViewController() -> UIViewController? {
        thumbnailViewControllerProvider?()
    }
    
    @MainActor
    public func makeActivityItemsConfiguration() -> (any UIActivityItemsConfigurationReading)? {
        activityProvider?()
    }
}
