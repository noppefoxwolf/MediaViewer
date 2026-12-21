import SwiftUI

internal struct BottomAttachmentOverlayView: View {
    let model: BottomAttachmentModel

    var body: some View {
        if model.hasVisibleAttachments {
            VStack(alignment: .leading, spacing: 8) {
                if let pageGroup = model.pageGroup {
                    PageGroupIndicatorView(
                        numberOfPages: pageGroup.count,
                        currentPage: pageGroup.currentOffset,
                        onSelectPage: { offset in
                            if let pageIndex = pageGroup.pageIndex(forOffset: offset) {
                                model.selectPageAction?(pageIndex)
                            }
                        }
                    )
                    .frame(maxWidth: .infinity, alignment: .center)
                }

                if let attachmentView = model.attachmentView {
                    attachmentView
                        .id(model.attachmentID)
                }

                if let itemAttachmentView = model.itemAttachmentView {
                    itemAttachmentView
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(alignment: .bottom) {
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .black.opacity(0.55), location: 0.35),
                        .init(color: .black.opacity(0.85), location: 1.0),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .padding(.top, -48)
                .ignoresSafeArea(edges: [.bottom, .horizontal])
                .allowsHitTesting(false)
            }
            .transition(.opacity)
            .opacity(model.isHidden ? 0 : 1)
            .allowsHitTesting(!model.isHidden)
            .environment(\.dismissMediaViewer, model.dismissAction)
        }
    }
}
