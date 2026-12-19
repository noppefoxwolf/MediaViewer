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
                    colors: [.clear, .black.opacity(0.65)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .padding(.top, -32)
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
