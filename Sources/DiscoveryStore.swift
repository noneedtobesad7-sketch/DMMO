import Combine
import SwiftUI

enum DiscoveryFeedState {
    case idle
    case loading
    case loaded([PurchasedItem])
    case failed(String)
}

/// 推荐与排行的数据源。推荐来自登录后的个性化推荐响应，排行来自公开的
/// FANZA 视频实时销量排行页面；两者都只读取官方页面自身已经加载的数据。
@MainActor
final class DiscoveryStore: ObservableObject {
    @Published private(set) var recommendations: DiscoveryFeedState = .idle
    @Published private(set) var ranking: DiscoveryFeedState = .idle

    private let recommendationsLoader = DiscoveryPageLoader()
    private let rankingLoader = DiscoveryPageLoader()

    func loadRecommendations(force: Bool = false) {
        if !force {
            switch recommendations {
            case .loading, .loaded:
                return
            default:
                break
            }
        }
        recommendations = .loading
        recommendationsLoader.load(kind: .recommendations) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let records):
                let items = self.map(records, kind: .recommendations)
                self.recommendations = items.isEmpty
                    ? .failed(L10n.t("推荐页面没有返回作品。", "おすすめページから作品が返されませんでした。"))
                    : .loaded(items)
            case .notLoggedIn:
                self.recommendations = .failed(L10n.t(
                    "需要登录 FANZA 才能读取个性化推荐。请在设置中切换 FANZA 后登录。",
                    "おすすめを読み取るにはFANZAへのログインが必要です。設定でFANZAに切り替えてログインしてください。"
                ))
            case .ageVerificationRequired:
                self.recommendations = .failed(L10n.t(
                    "FANZA 需要先完成年龄确认。请在设置切到 FANZA，打开官方网页完成确认后再刷新。",
                    "FANZAの年齢確認が必要です。設定でFANZAに切り替え、公式ページで確認してから再読み込みしてください。"
                ))
            case .failure(let message):
                self.recommendations = .failed(message)
            }
        }
    }

    func loadRanking(force: Bool = false) {
        if !force {
            switch ranking {
            case .loading, .loaded:
                return
            default:
                break
            }
        }
        ranking = .loading
        rankingLoader.load(kind: .ranking) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let records):
                // 官方实时 2D 视频排行每页 40 项；即使页面返回更多也按需求只显示 40 项。
                let items = Array(self.map(records, kind: .ranking).prefix(40))
                self.ranking = items.isEmpty
                    ? .failed(L10n.t("排行页面没有返回作品。", "ランキングページから作品が返されませんでした。"))
                    : .loaded(items)
            case .notLoggedIn:
                self.ranking = .failed(L10n.t(
                    "读取排行时进入了登录页，请稍后重试。",
                    "ランキングの読み込み時にログイン画面へ移動しました。しばらくしてから再試行してください。"
                ))
            case .ageVerificationRequired:
                self.ranking = .failed(L10n.t(
                    "FANZA 需要先完成年龄确认。请在设置切到 FANZA，打开官方网页完成确认后再刷新。",
                    "FANZAの年齢確認が必要です。設定でFANZAに切り替え、公式ページで確認してから再読み込みしてください。"
                ))
            case .failure(let message):
                self.ranking = .failed(message)
            }
        }
    }

    private func map(_ records: [DiscoveryRecord], kind: DiscoveryKind) -> [PurchasedItem] {
        let palettes: [[Color]] = [
            [Color(red: 0.16, green: 0.32, blue: 0.72), Color(red: 0.42, green: 0.22, blue: 0.62)],
            [Color(red: 0.78, green: 0.32, blue: 0.18), Color(red: 0.62, green: 0.16, blue: 0.34)],
            [Color(red: 0.10, green: 0.48, blue: 0.44), Color(red: 0.14, green: 0.29, blue: 0.54)],
            [Color(red: 0.36, green: 0.22, blue: 0.64), Color(red: 0.17, green: 0.37, blue: 0.63)]
        ]

        return records.enumerated().compactMap { index, record in
            guard let url = URL(string: record.url), DMMService.isOfficial(url) else { return nil }
            let title = record.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { return nil }
            var thumbnailURL: URL?
            if let imageURL = URL(string: record.image),
               let scheme = imageURL.scheme?.lowercased(),
               scheme == "https" || scheme == "http" {
                thumbnailURL = imageURL
            }
            return PurchasedItem(
                id: UUID(),
                title: title,
                mediaType: .video,
                qualityBadge: "",
                runtimeMinutes: 0,
                palette: palettes[index % palettes.count],
                isFavorite: false,
                isInMyList: false,
                isInHistory: false,
                streamingQualities: [],
                downloadQualities: [],
                downloadSizesMB: [],
                sourceURL: url,
                thumbnailURL: thumbnailURL,
                sourceService: .fanza,
                priceYen: record.priceYen,
                hasMultiplePrices: record.hasMultiplePrices ?? false,
                rank: kind == .ranking ? record.rank : nil,
                cropRightHalf: kind == .ranking
            )
        }
    }
}
