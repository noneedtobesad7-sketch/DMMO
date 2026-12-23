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
    private var didBridgeFanza = false

    init(
        homeURL: URL,
        detectsLoginSuccess: Bool = false,
        autoConfirmsAdultGravure: Bool = false,
        savedAccount: SavedDMMAccount? = nil
    ) {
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
        if let savedAccount, let autofillSource = Self.autofillJavaScript(for: savedAccount) {
            configuration.userContentController.addUserScript(WKUserScript(
                source: autofillSource,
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

    /// 凭据来自用户主动填写并存入本机 Keychain 的保存账号；只对 DMM 官方账号页自动填入，
    /// 不点击提交、不绕过验证码或两步验证。脚本本身不写入任何日志。
    static func autofillJavaScript(for account: SavedDMMAccount) -> String? {
        guard let data = try? JSONEncoder().encode([account.loginID, account.password]),
              let credentials = String(data: data, encoding: .utf8)
        else { return nil }
        return """
        (() => {
          const credentials = \(credentials);
          let attempts = 0;
          const fill = () => {
            attempts += 1;
            if (!/(^|\\.)accounts\\.dmm\\.(com|co\\.jp)$/.test(location.hostname || '')) return;
            const inputs = Array.from(document.querySelectorAll('input'));
            const idInput = inputs.find((el) => el.type !== 'password' && el.type !== 'hidden' &&
              ['text', 'email', 'tel'].includes(el.type) && el.offsetParent !== null);
            const passwordInput = inputs.find((el) => el.type === 'password' && el.offsetParent !== null);
            if (!idInput || !passwordInput) {
              if (attempts < 24) setTimeout(fill, 400);
              return;
            }
            const setNative = (el, value) => {
              const proto = el instanceof HTMLTextAreaElement ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype;
              const setter = Object.getOwnPropertyDescriptor(proto, 'value')?.set;
              if (setter) setter.call(el, value); else el.value = value;
              el.dispatchEvent(new Event('input', { bubbles: true }));
              el.dispatchEvent(new Event('change', { bubbles: true }));
            };
            setNative(idInput, credentials[0]);
            setNative(passwordInput, credentials[1]);
          };
          fill();
        })();
        """
    }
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
            // DMM 登录完成后经过官方跨服务交换页，给 FANZA 建立同一账号的会话。
            if host.hasSuffix("dmm.com"), !didBridgeFanza {
                didBridgeFanza = true
                webView.load(URLRequest(url: DMMService.fanzaSSOExchangeURL))
                return
            }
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
