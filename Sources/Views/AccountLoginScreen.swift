import SwiftUI

/// A full-screen WKWebView dedicated to the official DMM group login flow.
/// It shares the persistent website data store with the main browser.
struct AccountLoginScreen: View {
    let service: DMMService

    @Environment(\.dismiss) private var dismiss
    @StateObject private var browser: DMMBrowserController

    init(service: DMMService) {
        self.service = service
        _browser = StateObject(wrappedValue: DMMBrowserController(homeURL: service.loginURL))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.white.ignoresSafeArea()

                DMMWebView(controller: browser)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if let message = browser.errorMessage {
                    WebLoadErrorView(message: message) {
                        browser.retry()
                    }
                }
            }
            .overlay(alignment: .top) {
                if browser.isLoading {
                    ProgressView(value: browser.progress)
                        .progressViewStyle(.linear)
                        .tint(Color.appBlue)
                        .accessibilityLabel("読み込み中")
                }
            }
            .navigationTitle("DMMにログイン")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("閉じる") {
                        dismiss()
                    }
                    .font(.system(size: 16, weight: .semibold))
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        browser.reload()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("再読み込み")
                }
            }
            .appNavigationBar()
        }
    }
}
