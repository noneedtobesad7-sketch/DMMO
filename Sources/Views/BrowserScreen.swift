import SwiftUI

struct BrowserScreen: View {
    @ObservedObject var browser: DMMBrowserController

    var body: some View {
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
        .navigationTitle("DMMO")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarLeading) {
                Button {
                    browser.goBack()
                } label: {
                    Image(systemName: "chevron.backward")
                }
                .disabled(!browser.canGoBack)
                .accessibilityLabel("戻る")

                Button {
                    browser.goForward()
                } label: {
                    Image(systemName: "chevron.forward")
                }
                .disabled(!browser.canGoForward)
                .accessibilityLabel("進む")
            }

            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button {
                    browser.goHome()
                } label: {
                    Image(systemName: "house")
                }
                .accessibilityLabel("ホーム")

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
