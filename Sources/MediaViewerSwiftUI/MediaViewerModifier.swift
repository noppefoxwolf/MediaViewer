public import MediaViewer
public import SwiftUI

public extension View {
    func mediaViewer(
        item: Binding<PreviewPage?>,
        items: [PreviewPage],
    ) -> some View {
        modifier(
            MediaViewerModifier(
                item: item,
                items: items,
            )
        )
    }
}

private struct MediaViewerModifier: ViewModifier {
    @Binding var item: PreviewPage?
    let items: [PreviewPage]

    func body(content: Content) -> some View {
        content.background {
            PresentationAnchor(
                item: $item,
                items: items,
            )
            .frame(width: 0, height: 0)
        }
    }
}
