import Combine
import UIKit
import WebKit

/// Owns one persistent WKWebView. Login, the main browser, and site-data clearing
/// all use WKWebsiteDataStore.default(), so DMM's own session cookies are shared.
@MainActor
final class DMMBrowserController: NSObject, ObservableObject {
    let webView: WKWebView

    @Published private(set) var canGoBack = false
    @Published private(set) var canGoForward = false
    @Published private(set) var isLoading = false
    @Published private(set) var progress = 0.0
    @Published private(set) var pageTitle = ""
    @Published private(set) var currentURL: URL?
    @Published private(set) var errorMessage: String?
    @Published private(set) var loginSucceeded = false

    private var homeURL: URL
    private var cancellables = Set<AnyCancellable>()
    private let detectsLoginSuccess: Bool

    init(homeURL: URL, detectsLoginSuccess: Bool = false, autoConfirmsAdultGravure: Bool = false) {
        self.homeURL = homeURL
        self.detectsLoginSuccess = detectsLoginSuccess

        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true

        if autoConfirmsAdultGravure {
            configuration.userContentController.addUserScript(WKUserScript(
                source: Self.adultConfirmationJavaScript,
                injectionTime: .atDocumentEnd,
                forMainFrameOnly: true
            ))
        }

        self.webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = true
        webView.scrollView.contentInsetAdjustmentBehavior = .automatic
        webView.isOpaque = true
        webView.backgroundColor = .white

        bindNavigationState()
        load(homeURL)
    }

    private func bindNavigationState() {
        webView.publisher(for: \.canGoBack)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] value in self?.canGoBack = value }
            .store(in: &cancellables)

        webView.publisher(for: \.canGoForward)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] value in self?.canGoForward = value }
            .store(in: &cancellables)

        webView.publisher(for: \.isLoading)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] value in self?.isLoading = value }
            .store(in: &cancellables)

        webView.publisher(for: \.estimatedProgress)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] value in self?.progress = value }
            .store(in: &cancellables)

        webView.publisher(for: \.title)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] value in self?.pageTitle = value ?? "" }
            .store(in: &cancellables)

        webView.publisher(for: \.url)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] value in self?.currentURL = value }
            .store(in: &cancellables)
    }

    /// Loads an official DMM group URL. Non-DMM top-level navigation is rejected.
    func load(_ url: URL) {
        guard DMMService.isOfficial(url) else {
            errorMessage = L10n.t(
                "DMMO 只显示 DMM 集团的官方站点。",
                "DMMOはDMMグループの公式サイトのみを表示します。"
            )
            return
        }

        errorMessage = nil
        isLoading = true
        progress = 0.05
        webView.load(URLRequest(url: url))
    }

    func openService(_ service: DMMService) {
        homeURL = service.homeURL
        load(homeURL)
    }

    func goHome() {
        load(homeURL)
    }

    func goBack() {
        guard webView.canGoBack else { return }
        errorMessage = nil
        webView.goBack()
    }

    func goForward() {
        guard webView.canGoForward else { return }
        errorMessage = nil
        webView.goForward()
    }

    func reload() {
        errorMessage = nil
        if webView.url != nil {
            webView.reload()
        } else {
            load(homeURL)
        }
    }

    func retry() {
        errorMessage = nil
        if webView.url != nil {
            webView.reload()
        } else {
            load(homeURL)
        }
    }

    /// Removes DMM session cookies and all other website data, then returns home.
    func clearWebsiteData(completion: (() -> Void)? = nil) {
        let store = webView.configuration.websiteDataStore
        store.removeData(
            ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
            modifiedSince: .distantPast
        ) { [weak self] in
            DispatchQueue.main.async {
                guard let self else {
                    completion?()
                    return
                }
                self.errorMessage = nil
                self.webView.load(URLRequest(url: self.homeURL))
                completion?()
            }
        }
    }

    private func report(_ error: Error) {
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
            return
        }
        isLoading = false
        errorMessage = nsError.localizedDescription
    }
}

private extension DMMBrowserController {
    /// 仅用于搜索页的成人向「グラビア」入口：DMM TV 会先显示一个说明页，
    /// 用户点「グラビア」按钮后才进入列表。自动点击官方按钮，不绕过登录或年龄设置。
    static let adultConfirmationJavaScript = """
    (() => {
      let attempts = 0;
      const tryEnter = () => {
        attempts += 1;
        const text = document.body ? document.body.innerText : '';
        const isNotice = text.indexOf('ここから先は') >= 0 && text.indexOf('成人向け表現') >= 0;
        if (isNotice) {
          const nodes = Array.from(document.querySelectorAll('button, a'));
          const button = nodes.find((el) => {
            if (!el || el.offsetParent === null) return false;
            return (el.textContent || '').replace(/\\s+/g, '').trim() === 'グラビア';
          });
          if (button) {
            button.click();
            return;
          }
        }
        if (attempts < 12) setTimeout(tryEnter, 450);
      };
      tryEnter();
    })();
    """
}

extension DMMBrowserController: WKNavigationDelegate {
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard navigationAction.targetFrame?.isMainFrame != false else {
            decisionHandler(.allow)
            return
        }

        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        let scheme = url.scheme?.lowercased() ?? ""
        if scheme == "about" || scheme == "data" || scheme == "blob" {
            decisionHandler(.allow)
            return
        }

        if DMMService.isOfficial(url) {
            errorMessage = nil
            decisionHandler(.allow)
            return
        }

        if ["http", "https", "mailto", "tel"].contains(scheme) {
            UIApplication.shared.open(url)
        }
        decisionHandler(.cancel)
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        errorMessage = nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        errorMessage = nil
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
        if detectsLoginSuccess, !loginSucceeded, let url = webView.url, let host = url.host?.lowercased(),
           DMMService.isOfficial(url), !host.hasPrefix("accounts.") {
            // 密码登录成功后 DMM 会把账号页面的子域跳回 www；稍等片刻让 WebKit 写入持久 Cookie。
            loginSucceeded = true
        }
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        report(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        report(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        isLoading = false
        errorMessage = L10n.t(
            "网页显示进程已终止，请重新加载。",
            "ページ表示プロセスが終了しました。再読み込みしてください。"
        )
    }
}

extension DMMBrowserController: WKUIDelegate {
    /// target="_blank" links stay in the same official-site browser.
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard let url = navigationAction.request.url else { return nil }

        if DMMService.isOfficial(url) {
            webView.load(URLRequest(url: url))
        } else {
            let scheme = url.scheme?.lowercased() ?? ""
            if ["http", "https", "mailto", "tel"].contains(scheme) {
                UIApplication.shared.open(url)
            }
        }
        return nil
    }
}
