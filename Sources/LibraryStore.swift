import Combine
import Foundation
import SwiftUI

enum LibrarySyncState: Equatable {
    case sample
    case loading
    case official(dmmCount: Int, fanzaCount: Int, notice: String?)
    case failure(String)
}

/// 已购页数据源：未登录时显示样本；登录后从 DMM 官方已购页面读取元数据。
@MainActor
final class LibraryStore: ObservableObject {
    @Published var items: [PurchasedItem]
    @Published private(set) var syncState: LibrarySyncState = .sample

    private let sampleItems: [PurchasedItem]
    private let loaderDMM = LibraryPageLoader()
    private let loaderFANZA = LibraryPageLoader()
    private var pendingResults: [DMMService: LibraryFetchResult] = [:]
    private var activeRequestID = UUID()

    init() {
        let samples: [PurchasedItem] = [
            PurchasedItem(
                id: UUID(),
                title: "【VR】示例作品 1 ～已购列表两行标题展示测试～",
                mediaType: .video,
                qualityBadge: "HQ",
                runtimeMinutes: 84,
                palette: [
                    Color(red: 0.20, green: 0.32, blue: 0.85),
                    Color(red: 0.55, green: 0.25, blue: 0.78)
                ],
                isFavorite: false,
                isInMyList: true,
                isInHistory: true,
                streamingQualities: ["HQ 画质", "UHQ 画质", "标准画质"],
                downloadQualities: ["UHQ", "HQ"],
                downloadSizesMB: [8302, 5085, 6581]
            ),
            PurchasedItem(
                id: UUID(),
                title: "【HD】示例作品 2 ～列表展示与收藏按钮测试～",
                mediaType: .video,
                qualityBadge: "HD",
                runtimeMinutes: 60,
                palette: [
                    Color(red: 0.95, green: 0.43, blue: 0.20),
                    Color(red: 0.78, green: 0.20, blue: 0.45)
                ],
                isFavorite: true,
                isInMyList: true,
                isInHistory: false,
                streamingQualities: ["HQ 画质", "标准画质"],
                downloadQualities: ["UHQ"],
                downloadSizesMB: [3200, 2800]
            ),
            PurchasedItem(
                id: UUID(),
                title: "【HQ】示例作品 3 ～写真分类展示测试～",
                mediaType: .gravure,
                qualityBadge: "HQ",
                runtimeMinutes: 45,
                palette: [
                    Color(red: 0.10, green: 0.60, blue: 0.55),
                    Color(red: 0.15, green: 0.35, blue: 0.65)
                ],
                isFavorite: false,
                isInMyList: false,
                isInHistory: true,
                streamingQualities: ["HQ 画质"],
                downloadQualities: ["UHQ"],
                downloadSizesMB: [5120]
            )
        ]
        self.sampleItems = samples
        self.items = samples
    }

    /// 应用启动时同时尝试恢复两边已登录的官方列表；都未登录时静默保留样本。
    func prepare() {
        fetchOfficial(announceNotLoggedIn: false)
    }

    /// 在设置页登录返回、从官方网页返回或手动刷新后，同时检查两边已购列表。
    func syncPurchased() {
        fetchOfficial(announceNotLoggedIn: true)
    }

    private func fetchOfficial(announceNotLoggedIn: Bool) {
        let requestID = UUID()
        activeRequestID = requestID
        pendingResults = [:]
        syncState = .loading

        for service in DMMService.allCases {
            let loader = service == .dmm ? loaderDMM : loaderFANZA
            loader.load(service: service) { [weak self] result in
                guard let self, self.activeRequestID == requestID else { return }
                self.pendingResults[service] = result
                if self.pendingResults.count == DMMService.allCases.count {
                    self.finishSync(announceNotLoggedIn: announceNotLoggedIn)
                }
            }
        }
    }

    /// 两个站点各自独立检查，成功读取的作品合并进已购页；一边失败不会清掉另一边的结果。
    private func finishSync(announceNotLoggedIn: Bool) {
        var byService: [DMMService: [PurchasedItem]] = [:]
        var problems: [String] = []

        for service in DMMService.allCases {
            guard let result = pendingResults[service] else {
                byService[service] = []
                continue
            }

            switch result {
            case .success(let records):
                let mapped = mapRecords(records, service: service)
                byService[service] = mapped
                if mapped.isEmpty {
                    problems.append("\(service.displayName)：官方已购列表为空")
                }
            case .notLoggedIn:
                byService[service] = []
                problems.append("\(service.displayName)：尚未登录或登录状态未生效")
            case .ageVerificationRequired:
                byService[service] = []
                problems.append("\(service.displayName)：需要先完成年龄确认")
            case .unexpectedPage:
                byService[service] = []
                problems.append("\(service.displayName)：官方页面跳到了未预期位置")
            case .failure(let message):
                byService[service] = []
                problems.append("\(service.displayName)：\(message)")
            }
        }
        pendingResults = [:]

        let dmmItems = byService[.dmm] ?? []
        let fanzaItems = byService[.fanza] ?? []
        var seenURLs = Set<String>()
        let merged = (dmmItems + fanzaItems).filter { item in
            guard let key = item.sourceURL?.absoluteString else { return true }
            return seenURLs.insert(key).inserted
        }

        guard !merged.isEmpty else {
            items = sampleItems
            if !announceNotLoggedIn {
                syncState = .sample
            } else {
                let details = problems.isEmpty
                    ? "官方已购列表为空或没有返回可显示的作品"
                    : problems.joined(separator: "；")
                syncState = .failure(
                    "没有读取到已购作品。\(details)。请确认需要检查的站点已分别登录；若官方网页能看到作品，请把这条提示发给开发者。"
                )
            }
            return
        }

        items = merged
        let notice: String? = problems.isEmpty
            ? nil
            : problems.joined(separator: "；") + "。"
        syncState = .official(
            dmmCount: dmmItems.count,
            fanzaCount: fanzaItems.count,
            notice: notice
        )
    }

    private func mapRecords(_ records: [DMMLibraryRecord], service: DMMService) -> [PurchasedItem] {
        records.enumerated().compactMap { index, record in
            makeOfficialItem(record, index: index, service: service)
        }
    }

    private func makeOfficialItem(
        _ record: DMMLibraryRecord,
        index: Int,
        service: DMMService
    ) -> PurchasedItem? {
        guard
            let sourceURL = URL(string: record.url),
            DMMService.isOfficial(sourceURL)
        else {
            return nil
        }

        let title = record.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return nil }

        var thumbnailURL: URL?
        if let url = URL(string: record.image),
           let scheme = url.scheme?.lowercased(),
           scheme == "https" || scheme == "http" {
            thumbnailURL = url
        }

        let palettes: [[Color]] = [
            [Color(red: 0.20, green: 0.32, blue: 0.85), Color(red: 0.55, green: 0.25, blue: 0.78)],
            [Color(red: 0.95, green: 0.43, blue: 0.20), Color(red: 0.78, green: 0.20, blue: 0.45)],
            [Color(red: 0.10, green: 0.60, blue: 0.55), Color(red: 0.15, green: 0.35, blue: 0.65)],
            [Color(red: 0.40, green: 0.26, blue: 0.78), Color(red: 0.14, green: 0.45, blue: 0.78)]
        ]

        return PurchasedItem(
            id: UUID(),
            title: title,
            mediaType: record.category == "gravure" ? .gravure : .video,
            qualityBadge: record.badge.trimmingCharacters(in: .whitespacesAndNewlines),
            runtimeMinutes: max(0, record.runtimeMinutes),
            palette: palettes[index % palettes.count],
            isFavorite: false,
            isInMyList: false,
            isInHistory: false,
            streamingQualities: [],
            downloadQualities: [],
            downloadSizesMB: [],
            sourceURL: sourceURL,
            thumbnailURL: thumbnailURL,
            detailText: "来自 \(service.displayName) 官方已购列表"
        )
    }

    func toggleFavorite(_ id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].isFavorite.toggle()
    }
}
