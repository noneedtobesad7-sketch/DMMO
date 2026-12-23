import Foundation
import SwiftUI

enum MediaType: String, CaseIterable, Identifiable {
    case video = "视频"
    case gravure = "写真"

    var id: String { rawValue }
}

enum LibraryFilter: String, CaseIterable, Identifiable {
    case all = "全部商品"
    case myList = "我的列表"
    case favorites = "已收藏"
    case history = "观看历史"

    var id: String { rawValue }
}

enum SortOrder: String, CaseIterable, Identifiable {
    case purchaseOrder = "按购买时间（新→旧）"
    case title = "按标题"
    case runtime = "按时长"

    var id: String { rawValue }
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
    var detailText: String? = nil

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
