import MediaViewer
import MediaViewerSwiftUI
import SwiftUI
import UIKit

struct SwiftUIExampleView: View {
    @State private var selectedItem: PreviewPage?
    @State private var previewPages = ExampleItem.samples.map(\.mediaPage)

    private let columns = [
        GridItem(.adaptive(minimum: 150), spacing: 8)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(Array(ExampleItem.samples.enumerated()), id: \.element) { index, item in
                        Button {
                            selectedItem = previewPages[index]
                        } label: {
                            ExampleItemThumbnail(item: item)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .navigationTitle("SwiftUI Example")
        }
        .mediaViewer(
            item: $selectedItem,
            items: previewPages
        )
    }
}

struct ExampleItemThumbnail: View {
    let item: ExampleItem

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            preview
                .frame(maxWidth: .infinity)
                .frame(height: 80)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 8))

            Text(item.title)
                .font(.caption.bold())
                .lineLimit(1)

            Text(item.subtitle)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var preview: some View {
        switch item {
        case .image(let image, _, _, _):
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        case .video:
            ZStack {
                Color.black
                Image(systemName: "play.circle.fill")
                    .foregroundColor(.white)
                    .font(.title)
            }
        case .asyncText:
            ZStack {
                Color.blue.opacity(0.2)
                Image(systemName: "sparkles")
                    .foregroundColor(.blue)
                    .font(.title)
            }
        case .customControls:
            ZStack {
                Color.purple.opacity(0.2)
                Image(systemName: "slider.horizontal.3")
                    .foregroundColor(.purple)
                    .font(.title)
            }
        case .failed:
            ZStack {
                Color.red.opacity(0.2)
                Image(systemName: "exclamationmark.circle")
                    .foregroundColor(.red)
                    .font(.title)
            }
        }
    }
}
