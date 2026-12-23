import SwiftUI

/// 全屏显示 DMM 官方页面。登录页和主站共用持久 Cookie，DMMO 不代填或读取凭据。
struct DMMWebScreen: View {
    let title: String

    @Environment(\.dismiss) private var dismiss
    @StateObject private var browser: DMMBrowserController

    init(title: String, url: URL) {
        self.title = title
        _browser = StateObject(wrappedValue: DMMBrowserController(homeURL: url))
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
                        .accessibilityLabel(L10n.t("加载中"))
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(L10n.t("关闭")) {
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
                    .accessibilityLabel(L10n.t("重新加载"))
                }
            }
            .appNavigationBar()
        }
    }
}
