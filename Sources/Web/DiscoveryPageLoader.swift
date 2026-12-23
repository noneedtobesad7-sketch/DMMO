import Foundation
import WebKit

enum DiscoveryKind: String, Equatable {
    case recommendations
    case ranking
    case dmmRecommendations
    case dmmRanking

    var feedKey: String {
        switch self {
        case .recommendations, .dmmRecommendations: return "recommendations"
        case .ranking, .dmmRanking: return "ranking"
        }
    }
}

struct DiscoveryRecord: Decodable {
    let title: String
    let url: String
    let image: String
    let priceYen: Int?
    let hasMultiplePrices: Bool?
    let rank: Int?
}

private struct DiscoveryCaptureEnvelope: Decodable {
    let kind: String
    let records: [DiscoveryRecord]
}

enum DiscoveryLoadResult {
    case success([DiscoveryRecord])
    case notLoggedIn
    case ageVerificationRequired
    case failure(String)
}

/// FANZA 视频的公开排行／登录后的个性化推荐。和新版页面使用相同的持久 Cookie，
/// 在文档开始时安装只读响应观察器；不主动请求任何私有接口。
@MainActor
final class DiscoveryPageLoader: NSObject {
    private static let messageName = "dmmoDiscoveryCapture"

    private let webView: WKWebView
    private var completion: ((DiscoveryLoadResult) -> Void)?
    private var expectedKind: DiscoveryKind = .recommendations
    private var candidateURLs: [URL] = []
    private var candidateIndex = 0
    private var loadID = UUID()
    private var pageTimer: DispatchWorkItem?

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        let controller = WKUserContentController()
        controller.addUserScript(
            WKUserScript(
                source: Self.captureJavaScript,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: true
            )
        )
        configuration.userContentController = controller
        self.webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()
        webView.navigationDelegate = self
        controller.add(self, name: Self.messageName)
    }

    func load(kind: DiscoveryKind, completion: @escaping (DiscoveryLoadResult) -> Void) {
        pageTimer?.cancel()
        webView.stopLoading()

        expectedKind = kind
        self.completion = completion
        loadID = UUID()
        candidateURLs = Self.urls(for: kind)
        candidateIndex = 0
        startCandidate(loadID)
    }

    private static func urls(for kind: DiscoveryKind) -> [URL] {
        switch kind {
        case .ranking:
            return [
                URL(string: "https://video.dmm.co.jp/av/ranking/?term=realtime")!
            ]
        case .recommendations:
            return [
                URL(string: "https://video.dmm.co.jp/av/")!,
                URL(string: "https://video.dmm.co.jp/mylibrary/")!
            ]
        case .dmmRanking:
            return [
                // DMM TV Adult 正式畅销列表（PPV，按销量 RANK 排序）。
                URL(string: "https://tv.dmm.com/vod/restrict/list/?viewing_types=PPV&sort=RANK")!
            ]
        case .dmmRecommendations:
            return [
                // DMM TV Adult 收视排行；用户指定用它作为推荐标签的数据源。
                URL(string: "https://tv.dmm.com/vod/restrict/ranking/")!
            ]
        }
    }

    private func startCandidate(_ id: UUID) {
        guard loadID == id, completion != nil else { return }
        pageTimer?.cancel()
        let timer = DispatchWorkItem { [weak self] in
            guard let self, self.loadID == id, self.completion != nil else { return }
            self.pageTimer?.cancel()
            self.candidateIndex += 1
            if self.candidateIndex < self.candidateURLs.count {
                self.startCandidate(id)
            } else {
                self.finish(.failure(L10n.t(
                    "官方页面没有返回可显示的推荐或排行数据。",
                    "公式ページから表示できるおすすめ・ランキングデータが返されませんでした。"
                )))
            }
        }
        pageTimer = timer
        DispatchQueue.main.asyncAfter(deadline: .now() + 14, execute: timer)
        webView.load(URLRequest(url: candidateURLs[candidateIndex]))
    }

    private func finish(_ result: DiscoveryLoadResult) {
        pageTimer?.cancel()
        pageTimer = nil
        let callback = completion
        completion = nil
        callback?(result)
    }
}

extension DiscoveryPageLoader: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let host = webView.url?.host?.lowercased() ?? ""
        let path = webView.url?.path.lowercased() ?? ""
        if host == "accounts.dmm.com" || host == "accounts.dmm.co.jp" || path.contains("/service/login") {
            finish(.notLoggedIn)
        } else if path.contains("age_check") {
            finish(.ageVerificationRequired)
        }
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }
        finish(.failure(L10n.t(
            "读取官方页面失败：\(error.localizedDescription)",
            "公式ページの読み込みに失敗しました：\(error.localizedDescription)"
        )))
    }
}

extension DiscoveryPageLoader: WKScriptMessageHandler {
    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard message.name == Self.messageName,
              let body = message.body as? String,
              let data = body.data(using: .utf8),
              let envelope = try? JSONDecoder().decode(DiscoveryCaptureEnvelope.self, from: data),
              (expectedKind == .dmmRecommendations ? (envelope.kind == "recommendations" || envelope.kind == "ranking") : envelope.kind == expectedKind.feedKey),
              !envelope.records.isEmpty,
              completion != nil
        else {
            return
        }
        finish(.success(envelope.records))
    }
}

extension DiscoveryPageLoader {
    private static let captureJavaScript = #"""
    (() => {
      if (window.__dmmoDiscoveryCaptureInstalled) return;
      window.__dmmoDiscoveryCaptureInstalled = true;

      const clean = (value) => String(value || '').replace(/\s+/g, ' ').trim();
      const numberOrNil = (value) => {
        const n = typeof value === 'number' ? value : (/^\d+$/.test(String(value || '')) ? Number(value) : NaN);
        return Number.isFinite(n) && n >= 0 ? Math.round(n) : null;
      };
      const firstPrice = (content) => {
        const pricing = content.pricing || {};
        const sales = content.salesInfo || {};
        const lowest = sales.lowestPrice || {};
        const candidates = [
          pricing.lowestEffectivePriceInclusiveTax,
          lowest.discountPrice,
          pricing.lowestRegularPriceInclusiveTax,
          lowest.price,
          pricing.price,
          content.price
        ];
        for (const candidate of candidates) {
          const value = numberOrNil(candidate);
          if (value !== null) return value;
        }
        return null;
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
      const normalize = (entry, rank, kind) => {
        if (!entry || typeof entry !== 'object') return null;
        const content = entry.content && typeof entry.content === 'object' ? entry.content : entry;
        const image = content.packageImage || {};
        const id = String(content.id || entry.id || '').trim();
        const title = clean(content.title);
        if (!id || !title) return null;
        const pricing = content.pricing || {};
        const sales = content.salesInfo || {};
        const priceYen = firstPrice(content);
        const multiple = pricing.hasMultiplePrices ?? sales.hasMultiplePrices ?? content.hasMultiplePrices;
        return {
          title: title,
          url: 'https://video.dmm.co.jp/' + pathFor(content) + '/content/?id=' + encodeURIComponent(id),
          image: image.largeUrl || image.mediumUrl || image.smallUrl || '',
          priceYen: priceYen,
          hasMultiplePrices: multiple === true,
          rank: kind === 'ranking' ? (numberOrNil(entry.rank) || rank) : null
        };
      };
      const unwrap = (value) => {
        if (Array.isArray(value)) return value;
        if (value && Array.isArray(value.items)) return value.items;
        if (value && Array.isArray(value.edges)) return value.edges.map((edge) => edge && edge.node).filter(Boolean);
        return [];
      };
      const normalizeDMMTV = (entry, rank, kind) => {
        if (!entry || typeof entry !== 'object') return null;
        const content = entry.video && typeof entry.video === 'object' ? entry.video : entry;
        const id = String(content.id || entry.id || '').trim();
        const title = clean(content.titleName || content.title || content.seasonName);
        if (!id || !title) return null;
        let image = content.packageImage || content.keyVisualImage || '';
        if (image && typeof image === 'object') image = image.largeUrl || image.mediumUrl || image.url || '';
        const lowest = (content.priceSummary && content.priceSummary.lowestPrice) ?? content.lowestPrice;
        return {
          title: title,
          url: 'https://tv.dmm.com/vod/restrict/detail/?season=' + encodeURIComponent(id),
          image: String(image || ''),
          priceYen: numberOrNil(lowest),
          hasMultiplePrices: false,
          rank: kind === 'ranking' ? (numberOrNil(entry.rank) || rank) : null
        };
      };
      const inspectResponse = (payload) => {
        let root = payload;
        if (typeof root === 'string') {
          if (root.indexOf('recommendedPPVContents') < 0 && root.indexOf('ppvContentRanking') < 0 &&
              root.indexOf('u2iRecommendedVideos') < 0 && root.indexOf('videoRankings') < 0 && root.indexOf('searchVideos') < 0) return;
          try { root = JSON.parse(root); } catch (_) { return; }
        }
        if (!root || typeof root !== 'object') return;

        const found = { recommendations: [], ranking: [] };
        const visit = (node, depth) => {
          if (!node || typeof node !== 'object' || depth > 15) return;
          if (Array.isArray(node)) {
            for (const value of node) visit(value, depth + 1);
            return;
          }
          for (const key of Object.keys(node)) {
            const value = node[key];
            if (key === 'recommendedPPVContents') {
              const list = unwrap(value);
              for (let i = 0; i < list.length; i += 1) {
                const record = normalize(list[i], null, 'recommendations');
                if (record) found.recommendations.push(record);
              }
            } else if (key === 'ppvContentRanking') {
              const list = unwrap(value);
              for (let i = 0; i < list.length; i += 1) {
                const record = normalize(list[i], i + 1, 'ranking');
                if (record) found.ranking.push(record);
              }
            } else if (key === 'u2iRecommendedVideos') {
              const list = unwrap(value);
              for (let i = 0; i < list.length; i += 1) {
                const record = normalizeDMMTV(list[i], null, 'recommendations');
                if (record) found.recommendations.push(record);
              }
            } else if (key === 'videoRankings') {
              const list = unwrap(value);
              for (let i = 0; i < list.length; i += 1) {
                const record = normalizeDMMTV(list[i], i + 1, 'ranking');
                if (record) found.ranking.push(record);
              }
            } else if (key === 'searchVideos') {
              const list = unwrap(value);
              for (let i = 0; i < list.length; i += 1) {
                const record = normalizeDMMTV(list[i], i + 1, 'ranking');
                if (record) found.ranking.push(record);
              }
            }
            visit(value, depth + 1);
          }
        };
        visit(root, 0);

        for (const kind of ['recommendations', 'ranking']) {
          const records = [];
          const seen = new Set();
          for (const record of found[kind]) {
            if (!seen.has(record.url)) {
              seen.add(record.url);
              records.push(record);
            }
          }
          if (records.length > 0) {
            try {
              window.webkit.messageHandlers.dmmoDiscoveryCapture.postMessage(JSON.stringify({ kind: kind, records: records }));
            } catch (_) {}
          }
        }
      };

      if (typeof window.fetch === 'function') {
        const originalFetch = window.fetch;
        window.fetch = function (...args) {
          return originalFetch.apply(this, args).then((response) => {
            try { response.clone().text().then(inspectResponse).catch(() => {}); } catch (_) {}
            return response;
          });
        };
      }
      if (window.XMLHttpRequest && XMLHttpRequest.prototype) {
        const originalOpen = XMLHttpRequest.prototype.open;
        const originalSend = XMLHttpRequest.prototype.send;
        XMLHttpRequest.prototype.open = function (...args) {
          return originalOpen.apply(this, args);
        };
        XMLHttpRequest.prototype.send = function (...args) {
          this.addEventListener('load', function () {
            try {
              inspectResponse(this.responseType === 'json' ? this.response : this.responseText);
            } catch (_) {}
          });
          return originalSend.apply(this, args);
        };
      }
    })();
    """#
}
