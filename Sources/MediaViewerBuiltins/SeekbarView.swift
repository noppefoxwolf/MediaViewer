public import AVKit
public import SwiftUI
public import UIKit

public struct SeekbarView: UIViewRepresentable {
    let player: AVPlayer

    public init(player: AVPlayer) {
        self.player = player
    }

    public func makeUIView(context: Context) -> Seekbar {
        Seekbar(player)
    }

    public func updateUIView(_ uiView: Seekbar, context: Context) {
        uiView.updatePlayer(player)
    }

    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: Seekbar, context: Context) -> CGSize? {
        let width = proposal.width ?? uiView.bounds.width
        guard width > 0 else { return nil }
        let fitting = uiView.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
        return CGSize(width: width, height: fitting.height)
    }
}
