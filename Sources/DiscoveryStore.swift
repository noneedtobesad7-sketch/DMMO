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
    private let dmmRecommendationsLoader = DiscoveryPageLoader()
    private let dmmRankingLoader = DiscoveryPageLoader()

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
        recommendationsLoader.load(kind: .recommendations) { [weak self] fanzaResult in
            guard let self else { return }
            self.dmmRecommendationsLoader.load(kind: .dmmRecommendations) { dmmResult in
                let fanzaItems = self.items(from: fanzaResult, kind: .recommendations, service: .fanza)
                let dmmItems = self.items(from: dmmResult, kind: .recommendations, service: .dmm)
                let items = dmmItems + fanzaItems
                self.recommendations = items.isEmpty
                    ? .failed(self.failureMessage(fanzaResult, dmmResult, feed: L10n.t("推荐", "おすすめ")))
                    : .loaded(items)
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
        rankingLoader.load(kind: .ranking) { [weak self] fanzaResult in
            guard let self else { return }
            self.dmmRankingLoader.load(kind: .dmmRanking) { dmmResult in
                let fanzaItems = self.items(from: fanzaResult, kind: .ranking, service: .fanza)
                let dmmItems = self.items(from: dmmResult, kind: .ranking, service: .dmm)
                let items = Array((dmmItems + fanzaItems).prefix(80))
                self.ranking = items.isEmpty
                    ? .failed(self.failureMessage(fanzaResult, dmmResult, feed: L10n.t("排行", "ランキング")))
                    : .loaded(items)
            }
        }
    }

    private func items(from result: DiscoveryLoadResult, kind: DiscoveryKind, service: DMMService) -> [PurchasedItem] {
        guard case .success(let records) = result else { return [] }
        return map(records, kind: kind, service: service)
    }

    private func failureMessage(_ first: DiscoveryLoadResult, _ second: DiscoveryLoadResult, feed: String) -> String {
        let detail: String
        if case .ageVerificationRequired = first {
            detail = L10n.t("FANZA需要先完成官方年龄确认。", "FANZAの公式年齢確認が必要です。")
        } else if case .notLoggedIn = first {
            detail = L10n.t("FANZA或DMM TV尚未登录。", "FANZAまたはDMM TVが未ログインです。")
        } else {
            detail = L10n.t("官方页面没有返回可显示的\(feed)数据。", "公式ページから表示できる\(feed)データが返されませんでした。")
        }
        return detail
    }

    private func map(_ records: [DiscoveryRecord], kind: DiscoveryKind, service: DMMService) -> [PurchasedItem] {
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
                sourceService: service,
                priceYen: record.priceYen,
                hasMultiplePrices: record.hasMultiplePrices ?? false,
                rank: kind == .ranking ? record.rank : nil,
                cropRightHalf: service == .fanza && kind == .ranking
            )
        }
    }
}
