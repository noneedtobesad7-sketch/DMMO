import Foundation
import WebKit

struct DMMLibraryRecord: Decodable {
    let title: String
    let url: String
    let image: String
    let badge: String
    let category: String
    let runtimeMinutes: Int
}

enum LibraryFetchResult {
    case success([DMMLibraryRecord])
    case notLoggedIn
    case ageVerificationRequired
    case unexpectedPage
    case failure(String)
}

/// 用与官方登录页相同的持久 Cookie 读取「已购商品」官方页面。
/// 只读取页面已经渲染出来的标题、封面和链接，不调用私有 API，不接触播放/DRM 链路。
@MainActor
final class LibraryPageLoader: NSObject {
    private static let captureMessageName = "dmmoLibraryCapture"

    private let webView: WKWebView
    private var completion: ((LibraryFetchResult) -> Void)?
    private var timeoutWorkItem: DispatchWorkItem?
    private var loadID = UUID()
    private var attempts = 0
    private var readValidJSON = false
    private var lastScriptErrorDescription: String?
    private let maximumAttempts = 8
    private var candidateURLs: [URL] = []
    private var candidateIndex = 0

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        let userContentController = WKUserContentController()
        userContentController.addUserScript(
            WKUserScript(
                source: Self.captureJavaScript,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: true
            )
        )
        configuration.userContentController = userContentController
        self.webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()
        webView.navigationDelegate = self
        userContentController.add(self, name: Self.captureMessageName)
    }

    func load(service: DMMService, completion: @escaping (LibraryFetchResult) -> Void) {
        timeoutWorkItem?.cancel()
        webView.stopLoading()

        let newID = UUID()
        loadID = newID
        candidateURLs = [service.libraryURL]
        candidateIndex = 0
        attempts = 0
        readValidJSON = false
        lastScriptErrorDescription = nil
        self.completion = completion

        let timeout = DispatchWorkItem { [weak self] in
            guard let self, self.loadID == newID else { return }
            self.finish(.failure(L10n.t(
                "读取 DMM 官方已购列表超时，请检查网络后重试。",
                "DMM公式の購入済み一覧の読み込みがタイムアウトしました。通信状況を確認して再試行してください。"
            )))
        }
        timeoutWorkItem = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 45, execute: timeout)

        startCandidate(for: newID)
    }

    private func startCandidate(for id: UUID) {
        guard loadID == id, completion != nil else { return }
        guard candidateIndex < candidateURLs.count else {
            finish(.success([]))
            return
        }
        attempts = 0
        readValidJSON = false
        lastScriptErrorDescription = nil
        webView.load(URLRequest(url: candidateURLs[candidateIndex]))
    }

    /// 当前候选没有可用结果时继续下一条；新站点只使用经过确认的已购页面 URL。
    private func tryNextCandidate(after result: LibraryFetchResult, for id: UUID) {
        guard loadID == id, completion != nil else { return }
        candidateIndex += 1
        if candidateIndex < candidateURLs.count {
            startCandidate(for: id)
        } else {
            finish(result)
        }
    }

    private func finish(_ result: LibraryFetchResult) {
        timeoutWorkItem?.cancel()
        timeoutWorkItem = nil
        let callback = completion
        completion = nil
        candidateURLs = []
        callback?(result)
    }

    private func classify(_ url: URL?) -> LibraryFetchResult? {
        guard let url else { return nil }
        let host = url.host?.lowercased() ?? ""
        let path = url.path.lowercased()

        if host == "accounts.dmm.com" || host == "accounts.dmm.co.jp" ||
            path.contains("/service/login") {
            return .notLoggedIn
        }
        if path.contains("age_check") {
            return .ageVerificationRequired
        }
        if !DMMService.isOfficial(url) {
            return .unexpectedPage
        }
        return nil
    }

    private func pollExtraction(for id: UUID) {
        guard loadID == id, completion != nil else { return }

        if let terminal = classify(webView.url) {
            switch terminal {
            case .notLoggedIn, .ageVerificationRequired:
                finish(terminal)
            default:
                tryNextCandidate(after: terminal, for: id)
            }
            return
        }

        attempts += 1
        webView.evaluateJavaScript(Self.extractorJavaScript) { [weak self] result, error in
            guard let self, self.loadID == id, self.completion != nil else { return }

            if let json = result as? String,
               let data = json.data(using: .utf8),
               let records = try? JSONDecoder().decode([DMMLibraryRecord].self, from: data) {
                self.readValidJSON = true
                self.lastScriptErrorDescription = nil
                if !records.isEmpty {
                    self.finish(.success(records))
                    return
                }
            } else if let error {
                // 页面切换/重定向期间执行脚本可能被取消，记录后等待下一轮。
                self.lastScriptErrorDescription = error.localizedDescription
            }

            if self.attempts >= self.maximumAttempts {
                if self.readValidJSON {
                    self.tryNextCandidate(after: .success([]), for: id)
                } else {
                    let detail = self.lastScriptErrorDescription ?? L10n.t(
                        "未能从官方页面取得数据。",
                        "公式ページからデータを取得できませんでした。"
                    )
                    self.tryNextCandidate(after: .failure(L10n.t(
                        "读取官方已购列表失败：\(detail)",
                        "公式の購入済み一覧の読み取りに失敗しました：\(detail)"
                    )), for: id)
                }
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                    self?.pollExtraction(for: id)
                }
            }
        }
    }

    /// 在页面脚本之前安装只读观察器。FANZA 新版视频站是 Next.js SPA，
    /// 已购内容由页面自己请求后渲染；这里只读取页面已经收到的响应，不主动调用 API。
    private static let captureJavaScript = #"""
    (() => {
      if (window.__dmmoCaptureInstalled) return;
      window.__dmmoCaptureInstalled = true;

      const qualityBadge = (raw) => {
        const value = String(raw || '').toUpperCase();
        if (value === 'QUALITY_GROUP_4K') return '4K';
        if (value === 'QUALITY_GROUP_HD') return 'HD';
        if (value === 'QUALITY_GROUP_SD') return 'SD';
        if (value === 'QUALITY_GROUP_VR_8K') return 'VR 8K';
        if (value === 'QUALITY_GROUP_VR_HQ') return 'VR HQ';
        if (value === 'QUALITY_GROUP_VR_STANDARD') return 'VR';
        return '';
      };

      const pathFor = (content) => {
        const floor = String(content.floor || '').toUpperCase();
        const contentType = String(content.contentType || '').toUpperCase();
        if (contentType === 'VR') return 'vr';
        if (floor === 'AMATEUR') return 'amateur';
        if (floor === 'ANIME') return 'anime';
        if (floor === 'CINEMA') return 'cinema';
        return 'av';
      };

      const toRecord = (item) => {
        if (!item || typeof item !== 'object' || !item.content) return null;
        const content = item.content;
        const id = String(item.id || content.id || '').trim();
        const title = String(content.title || '').trim();
        if (!id || !title) return null;
        const image = content.packageImage && (content.packageImage.largeUrl || content.packageImage.mediumUrl);
        return {
          title: title,
          url: 'https://video.dmm.co.jp/mylibrary/content/?id=' + encodeURIComponent(id),
          image: image || '',
          badge: qualityBadge(item.highestQualityGroup),
          category: 'video',
          runtimeMinutes: 0
        };
      };

      const sendFromResponse = (payload) => {
        let root = payload;
        if (typeof root === 'string') {
          if (root.indexOf('ppvLibrary') < 0 && root.indexOf('purchasedVideos') < 0) return;
          try { root = JSON.parse(root); } catch (_) { return; }
        }
        if (!root || typeof root !== 'object') return;

        const primary = [];
        const secondary = [];
        const seenPrimary = new Set();
        const seenSecondary = new Set();
        const dmmTV = [];
        const seenDMMTV = new Set();
        const visit = (node, depth) => {
          if (!node || typeof node !== 'object' || depth > 14) return;
          if (Array.isArray(node)) {
            for (const value of node) visit(value, depth + 1);
            return;
          }
          for (const key of Object.keys(node)) {
            const value = node[key];
            // 只认已购列表本身。searchContentViewingRightsSummaryList 是搜索/推荐，不在白名单里。
            if ((key === 'mylibraryList' || key === 'contentViewingRightsSummaryList') &&
                value && Array.isArray(value.items)) {
              const target = key === 'mylibraryList' ? primary : secondary;
              const seen = key === 'mylibraryList' ? seenPrimary : seenSecondary;
              for (const item of value.items) {
                const record = toRecord(item);
                if (record && !seen.has(record.url)) {
                  seen.add(record.url);
                  target.push(record);
                }
              }
            }
            // DMM TV 的已购查询：viewer.purchasedVideos.edges[].node.video
            if (key === 'purchasedVideos' && value && Array.isArray(value.edges)) {
              for (const edge of value.edges) {
                const node = edge && edge.node;
                const video = node && node.video;
                if (!video) continue;
                const seasonId = String(video.id || node.id || '').trim();
                const title = String(video.titleName || video.title || video.seasonName || '').trim();
                if (!seasonId || !title) continue;
                let image = video.packageImage || video.keyVisualImage || video.keyVisualWithoutLogoImage || '';
                if (image && typeof image === 'object') {
                  image = image.largeUrl || image.mediumUrl || image.url || '';
                }
                const detailURL = 'https://tv.dmm.com/vod/restrict/detail/?season=' + encodeURIComponent(seasonId);
                if (seenDMMTV.has(detailURL)) continue;
                seenDMMTV.add(detailURL);
                dmmTV.push({
                  title: title,
                  url: detailURL,
                  image: String(image || ''),
                  badge: '',
                  category: 'video',
                  runtimeMinutes: 0
                });
              }
            }
            visit(value, depth + 1);
          }
        };
        visit(root, 0);

        // Mylibrary 是完整已购列表；DeliveryNotice 等其他查询的摘要只在没有主列表时兜底。
        const records = primary.length > 0 ? primary : (secondary.length > 0 ? secondary : dmmTV);
        if (records.length > 0) {
          try {
            window.webkit.messageHandlers.dmmoLibraryCapture.postMessage(JSON.stringify(records));
          } catch (_) {}
        }
      };

      if (typeof window.fetch === 'function') {
        const originalFetch = window.fetch;
        window.fetch = function (...args) {
          return originalFetch.apply(this, args).then((response) => {
            try {
              response.clone().text().then(sendFromResponse).catch(() => {});
            } catch (_) {}
            return response;
          });
        };
      }

      if (window.XMLHttpRequest && XMLHttpRequest.prototype) {
        const originalOpen = XMLHttpRequest.prototype.open;
        const originalSend = XMLHttpRequest.prototype.send;
        XMLHttpRequest.prototype.open = function (...args) {
          this.__dmmoRequestURL = String(args[1] || '');
          return originalOpen.apply(this, args);
        };
        XMLHttpRequest.prototype.send = function (...args) {
          this.addEventListener('load', function () {
            try {
              const body = this.responseType === 'json' ? this.response : this.responseText;
              sendFromResponse(body);
            } catch (_) {}
          });
          return originalSend.apply(this, args);
        };
      }
    })();
    """#

    /// 只读 DOM 中的已购作品链接、标题、封面和可见标记。
    private static let extractorJavaScript = #"""
    (() => {
      const clean = (value) => (value || '').replace(/\s+/g, ' ').trim();
      const absolute = (value) => {
        if (!value) return null;
        try { return new URL(value, location.href).href; } catch (_) { return null; }
      };
      const isOfficial = (host) => {
        const h = host.toLowerCase();
        return h === 'dmm.com' || h.endsWith('.dmm.com') || h === 'dmm.co.jp' || h.endsWith('.dmm.co.jp');
      };
      const isProductLink = (href) => {
        try {
          const u = new URL(href);
          if (!isOfficial(u.hostname)) return false;
          const target = (u.pathname + u.search).toLowerCase();
          if (target.includes('mylibrary') || target.includes('/service/login') || target.includes('age_check')) return false;
          return target.includes('cid=') || target.includes('/cid/') || target.includes('/detail/') || target.includes('/content/');
        } catch (_) { return false; }
      };

      // 官方前端确实会展示这些推荐架标题。只读取已购区，不能把推荐商品当购买记录。
      const recommendationPattern = /あなたと好みが似た人が見ている商品|あなたにおすすめの|おすすめ(商品|最新作|準新作|予約商品)|この商品を買った人は|最近チェックした商品|関連商品/;
      const negativeRoots = [];
      const headingNodes = document.querySelectorAll('h1, h2, h3, h4, h5, h6, [role="heading"], [class*="title"], [class*="heading"]');
      for (const heading of Array.from(headingNodes)) {
        if (heading.closest('a[href]')) continue;
        const headingText = clean(heading.textContent);
        if (!headingText || headingText.length > 100 || !recommendationPattern.test(headingText)) continue;
        let root = heading.parentElement;
        for (let depth = 0; root && depth < 7 && root !== document.body; depth += 1, root = root.parentElement) {
          const links = Array.from(root.querySelectorAll('a[href]'));
          const productCount = links.filter((link) => isProductLink(absolute(link.getAttribute('href')))).length;
          if (productCount >= 2) {
            negativeRoots.push(root);
            break;
          }
        }
      }

      const results = [];
      const seen = new Set();
      for (const anchor of Array.from(document.querySelectorAll('a[href]'))) {
        if (negativeRoots.some((root) => root.contains(anchor))) continue;
        const href = absolute(anchor.getAttribute('href'));
        if (!href || !isProductLink(href)) continue;

        const u = new URL(href);
        const cidMatch = u.pathname.match(/cid[=\/]([^\/?]+)/i);
        const key = (u.searchParams.get('cid') || (cidMatch ? cidMatch[1] : '') || href).toLowerCase();
        if (seen.has(key)) continue;

        const container = anchor.closest('li, article, [class*="item"], [class*="product"], [class*="content"], [class*="card"]');
        const img = anchor.querySelector('img') || (container ? container.querySelector('img') : null);
        const alt = clean(img ? (img.getAttribute('alt') || img.getAttribute('title')) : '');
        let title = alt || clean(anchor.innerText || anchor.textContent) || clean(anchor.getAttribute('title'));
        if (!title && container) title = clean(container.innerText || container.textContent);
        title = title.replace(/(購入済み|視聴する|詳細を見る|今すぐ見る|再生する)/g, ' ').replace(/\s+/g, ' ').trim();
        if (!title || title.length < 2) continue;
        if (title.length > 240) title = title.slice(0, 240) + '…';

        let image = '';
        if (img) {
          image = img.currentSrc || img.getAttribute('src') || img.getAttribute('data-src') || img.getAttribute('data-original') || '';
          if ((!image || image.startsWith('data:')) && img.getAttribute('srcset')) {
            image = img.getAttribute('srcset').split(',')[0].trim().split(' ')[0];
          }
          if (!image) {
            const source = anchor.querySelector('source');
            if (source && source.getAttribute('srcset')) image = source.getAttribute('srcset').split(',')[0].trim().split(' ')[0];
          }
        }
        if (!image) {
          const style = (container ? container.querySelector('[style*="background-image"]') : null) || (anchor.getAttribute('style') ? anchor : null);
          if (style) {
            const bg = style.getAttribute('style') || '';
            const match = bg.match(/url\(["']?([^"')]+)["']?\)/i);
            if (match) image = match[1];
          }
        }
        image = absolute(image) || '';

        const nearby = container ? clean(container.innerText || container.textContent) : '';
        const probe = (alt + ' ' + clean(anchor.innerText || anchor.textContent) + ' ' + nearby).slice(0, 1500);
        const badgeTokens = (probe.match(/\b(UHQ|UHD|FHD|4K|HD|HQ)\b/gi) || [])
          .map((value) => value.toUpperCase());
        const badge = ['UHQ', 'UHD', 'FHD', '4K', 'HD', 'HQ'].find((value) => badgeTokens.includes(value)) || '';
        const minutesMatch = probe.match(/(\d{1,3})\s*分/);
        const category = /gravure|グラビア|写真/i.test(href + ' ' + probe) ? 'gravure' : 'video';

        seen.add(key);
        results.push({
          title: title,
          url: href,
          image: image,
          badge: badge,
          category: category,
          runtimeMinutes: minutesMatch ? parseInt(minutesMatch[1], 10) : 0
        });
        if (results.length >= 200) break;
      }
      return JSON.stringify(results);
    })()
    """#
}

extension LibraryPageLoader: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let id = loadID
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            self?.pollExtraction(for: id)
        }
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }
        tryNextCandidate(after: .failure(L10n.t(
            "无法打开官方已购列表：\(error.localizedDescription)",
            "公式の購入済み一覧を開けません：\(error.localizedDescription)"
        )), for: loadID)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }
        tryNextCandidate(after: .failure(L10n.t(
            "读取官方已购列表失败：\(error.localizedDescription)",
            "公式の購入済み一覧の読み取りに失敗しました：\(error.localizedDescription)"
        )), for: loadID)
    }
}

extension LibraryPageLoader: WKScriptMessageHandler {
    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard message.name == Self.captureMessageName,
              let body = message.body as? String,
              let data = body.data(using: .utf8),
              let records = try? JSONDecoder().decode([DMMLibraryRecord].self, from: data),
              !records.isEmpty,
              completion != nil
        else {
            return
        }
        finish(.success(records))
    }
}
