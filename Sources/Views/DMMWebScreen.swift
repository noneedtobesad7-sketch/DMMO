import SwiftUI
import Translation

/// 全屏显示 DMM 官方页面。登录页和主站共用持久 Cookie，DMMO 不代填或读取凭据。
struct DMMWebScreen: View {
    let title: String
    let closesOnLoginSuccess: Bool
    let allowsTranslation: Bool

    @Environment(\.dismiss) private var dismiss
    @StateObject private var browser: DMMBrowserController
    @State private var translationConfiguration: TranslationSession.Configuration?

    init(
        title: String,
        url: URL,
        closesOnLoginSuccess: Bool = false,
        autoConfirmsAdultGravure: Bool = false,
        savedAccount: SavedDMMAccount? = nil,
        allowsTranslation: Bool = true
    ) {
        self.title = title
        self.closesOnLoginSuccess = closesOnLoginSuccess
        self.allowsTranslation = allowsTranslation
        _browser = StateObject(wrappedValue: DMMBrowserController(
            homeURL: url,
            detectsLoginSuccess: closesOnLoginSuccess,
            autoConfirmsAdultGravure: autoConfirmsAdultGravure,
            savedAccount: savedAccount
        ))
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
            .overlay(alignment: .bottom) {
                if let message = browser.translationMessage {
                    Text(message)
                        .font(.system(size: 13))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(Color.black.opacity(0.78)))
                        .padding(.horizontal, 18)
                        .padding(.bottom, 18)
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

                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    if allowsTranslation {
                        Button {
                            translationConfiguration = TranslationSession.Configuration(
                                source: Locale.Language(identifier: "ja"),
                                target: Locale.Language(identifier: "zh-Hans")
                            )
                        } label: {
                            Text(browser.isTranslating ? L10n.t("翻译中…") : L10n.t("翻译"))
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .disabled(browser.isTranslating)
                        .accessibilityLabel(L10n.t("将官方网页翻译为简体中文"))
                    }

                    Button {
                        browser.reload()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel(L10n.t("重新加载"))
                }
            }
            .appNavigationBar()
            .onChange(of: browser.loginSucceeded) { _, succeeded in
                guard closesOnLoginSuccess, succeeded else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    dismiss()
                }
            }
        }
        .translationTask(translationConfiguration) { session in
            await browser.translateVisiblePage(using: session)
        }
    }
}
