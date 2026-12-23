import SwiftUI
import WebKit

/// Bridges the controller-owned WKWebView into SwiftUI without recreating it.
struct DMMWebView: UIViewRepresentable {
    @ObservedObject var controller: DMMBrowserController

    func makeUIView(context: Context) -> WKWebView {
        controller.webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // Navigation is driven by DMMBrowserController.
    }
}
