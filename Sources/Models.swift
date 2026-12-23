import Foundation
import SwiftUI

enum MediaType: String, CaseIterable, Identifiable {
    case video
    case gravure

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .video: return L10n.t("视频")
        case .gravure: return L10n.t("写真")
        }
    }
}

enum LibraryFilter: String, CaseIterable, Identifiable {
    case all
    case myList
    case favorites
    case history

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .all: return L10n.t("全部商品")
        case .myList: return L10n.t("我的列表")
        case .favorites: return L10n.t("已收藏")
        case .history: return L10n.t("观看历史")
        }
    }
}

enum SortOrder: String, CaseIterable, Identifiable {
    case purchaseOrder
    case title
    case runtime

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .purchaseOrder: return L10n.t("按购买时间（新→旧）")
        case .title: return L10n.t("按标题")
        case .runtime: return L10n.t("按时长")
        }
    }
}

struct PurchasedItem: Identifiable {
    let id: UUID
    let title: String
    let mediaType: MediaType
    let qualityBadge: String
    let runtimeMinutes: Int
    let palette: [Color]
    var isFavorite: Bool
    var isInMyList: Bool
    var isInHistory: Bool
    let streamingQualities: [String]
    let downloadQualities: [String]
    let downloadSizesMB: [Int]
    /// 非空表示这一行来自 DMM 官方已购列表；样本行的来源为空。
    var sourceURL: URL? = nil
    var thumbnailURL: URL? = nil
    var sourceService: DMMService? = nil
    var priceYen: Int? = nil
    var hasMultiplePrices: Bool = false
    var rank: Int? = nil
    /// 仅 FANZA 已购的双面宽图需要取右半边；推荐、排行、DMM TV 的竖版正面图不裁。
    var cropRightHalf: Bool = false

    var partCount: Int {
        max(downloadSizesMB.count, 1)
    }

    var isSample: Bool {
        sourceURL == nil
    }
}

struct PlaybackSelection: Identifiable {
    let id = UUID()
    let item: PurchasedItem
    let part: Int
    let quality: String

    init(item: PurchasedItem, part: Int, quality: String) {
        self.item = item
        self.part = part
        self.quality = quality
    }
}
