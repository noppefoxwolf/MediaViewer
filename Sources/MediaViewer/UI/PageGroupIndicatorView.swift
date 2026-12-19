import SwiftUI
import UIKit

internal struct PageGroupIndicatorView: UIViewRepresentable {
    let numberOfPages: Int
    let currentPage: Int
    let onSelectPage: @MainActor (Int) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelectPage: onSelectPage)
    }

    func makeUIView(context: Context) -> UIPageControl {
        let control = UIPageControl()
        control.hidesForSinglePage = true
        control.backgroundStyle = .minimal
        control.currentPageIndicatorTintColor = .white
        control.pageIndicatorTintColor = UIColor.white.withAlphaComponent(0.35)
        control.numberOfPages = numberOfPages
        control.currentPage = currentPage
        control.addTarget(
            context.coordinator,
            action: #selector(Coordinator.valueChanged(_:)),
            for: .valueChanged
        )
        return control
    }

    func updateUIView(_ uiView: UIPageControl, context: Context) {
        context.coordinator.onSelectPage = onSelectPage
        if uiView.numberOfPages != numberOfPages {
            uiView.numberOfPages = numberOfPages
        }
        if uiView.currentPage != currentPage {
            uiView.currentPage = currentPage
        }
    }

    @MainActor
    final class Coordinator: NSObject {
        var onSelectPage: @MainActor (Int) -> Void

        init(onSelectPage: @escaping @MainActor (Int) -> Void) {
            self.onSelectPage = onSelectPage
        }

        @objc func valueChanged(_ sender: UIPageControl) {
            onSelectPage(sender.currentPage)
        }
    }
}
