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
                ZStack {
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .environment(\.colorScheme, .dark)
                        .mask {
                            LinearGradient(
                                stops: [
                                    .init(color: .clear, location: 0),
                                    .init(color: .black, location: 0.4),
                                    .init(color: .black, location: 1.0),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        }
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .black.opacity(0.6), location: 0.35),
                            .init(color: .black.opacity(0.88), location: 1.0),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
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

#Preview("White Background") {
    let model = BottomAttachmentModel()
    model.setAttachment(
        PreviewAttachment(id: "preview-white") {
            VStack(alignment: .leading, spacing: 4) {
                Text("IMG_0042.HEIC")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("真っ白な背景の上に白文字のキャプションを乗せたケースです。グラデーションの濃さと視認性を確認できます。")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
    )

    return ZStack(alignment: .bottom) {
        Color.white
            .ignoresSafeArea()
        BottomAttachmentOverlayView(model: model)
    }
}

#Preview("Overlapping Text on White") {
    let model = BottomAttachmentModel()
    model.setAttachment(
        PreviewAttachment(id: "preview-overlap") {
            VStack(alignment: .leading, spacing: 4) {
                Text("キャプションのタイトル")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("背景に文字が並んでいるスクリーンショットやドキュメント画像の上に、白文字のattachmentが重なったケースです。")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
    )

    return ZStack(alignment: .bottom) {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(0..<30, id: \.self) { index in
                    Text("背景の本文テキスト行 \(index + 1): Lorem ipsum dolor sit amet, consectetur adipiscing elit. ここに画像の文字が重なります。")
                        .font(.body)
                        .foregroundStyle(.black)
                }
            }
            .padding()
        }
        .background(Color.white)
        .ignoresSafeArea(edges: .bottom)

        BottomAttachmentOverlayView(model: model)
    }
}

#Preview("Overlapping Text on Black") {
    let model = BottomAttachmentModel()
    model.setAttachment(
        PreviewAttachment(id: "preview-overlap-black") {
            VStack(alignment: .leading, spacing: 4) {
                Text("キャプションのタイトル")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("黒背景に白文字が並んでいるダークモードのスクリーンショットの上に、白文字のattachmentが重なったケースです。")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
    )

    return ZStack(alignment: .bottom) {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(0..<30, id: \.self) { index in
                    Text("背景の本文テキスト行 \(index + 1): Lorem ipsum dolor sit amet, consectetur adipiscing elit. ここに画像の文字が重なります。")
                        .font(.body)
                        .foregroundStyle(.white)
                }
            }
            .padding()
        }
        .background(Color.black)
        .ignoresSafeArea(edges: .bottom)

        BottomAttachmentOverlayView(model: model)
    }
}
