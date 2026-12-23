import Combine
import Foundation
import SwiftUI

enum LibrarySyncState: Equatable {
    case sample
    case loading(DMMService)
    case official(DMMService, Int)
    case empty(DMMService)
    case failure(DMMService, String)
}

/// 已购页数据源：未登录时显示样本；登录后从 DMM 官方已购页面读取元数据。
@MainActor
final class LibraryStore: ObservableObject {
    @Published var items: [PurchasedItem]
    @Published private(set) var syncState: LibrarySyncState = .sample
    /// 实际读出作品的那个官方站点，用于把设置里的站点选择同步过去。
    @Published private(set) var resolvedService: DMMService?

    private let sampleItems: [PurchasedItem]
    private let loader = LibraryPageLoader()
    private var cachedOfficialItems: [PurchasedItem] = []
    private var cachedService: DMMService?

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

    /// 应用启动/切换站点时尝试恢复已登录的官方列表；未登录时静默保留样本。
    func prepare(service: DMMService) {
        fetchOfficial(service: service, announceNotLoggedIn: false)
    }

    /// 在设置页登录返回、从官方网页返回或手动刷新后调用。
    func syncPurchased(service: DMMService) {
        fetchOfficial(service: service, announceNotLoggedIn: true)
    }

    private func fetchOfficial(service: DMMService, announceNotLoggedIn: Bool) {
        syncState = .loading(service)

        loader.load(service: service) { [weak self] result in
            guard let self else { return }
            self.handlePrimary(
                result,
                requested: service,
                announceNotLoggedIn: announceNotLoggedIn
            )
        }
    }

    /// 先读所选站点；若为空、需要登录/年龄确认或读取失败，自动再查另一个站点。
    /// 这样从旧版默认 DMM.com 升级、或实际购买在 FANZA 时，不会误报“没有作品”。
    private func handlePrimary(
        _ result: LibraryFetchResult,
        requested: DMMService,
        announceNotLoggedIn: Bool
    ) {
        if case .success(let records) = result {
            let mapped = mapRecords(records, service: requested)
            if !mapped.isEmpty {
                applyOfficial(mapped, service: requested)
                return
            }
        }

        let alternate = requested.other
        syncState = .loading(alternate)
        loader.load(service: alternate) { [weak self] alternateResult in
            guard let self else { return }
            self.handleAlternate(
                alternateResult,
                primary: result,
                requested: requested,
                alternate: alternate,
                announceNotLoggedIn: announceNotLoggedIn
            )
        }
    }

    private func handleAlternate(
        _ result: LibraryFetchResult,
        primary: LibraryFetchResult,
        requested: DMMService,
        alternate: DMMService,
        announceNotLoggedIn: Bool
    ) {
        switch result {
        case .success(let records):
            let mapped = mapRecords(records, service: alternate)
            if !mapped.isEmpty {
                applyOfficial(mapped, service: alternate)
                return
            }

            cachedOfficialItems = []
            cachedService = nil
            resolvedService = nil
            items = []
            syncState = .failure(
                alternate,
                "\(summarize(primary, service: requested))；\(alternate.displayName) 官方已购列表也为空。请点「打开 DMM 官方网页」确认当前账号能看到已购作品。"
            )

        case .notLoggedIn:
            if case .notLoggedIn = primary {
                cachedOfficialItems = []
                cachedService = nil
                resolvedService = nil
                items = sampleItems
                if announceNotLoggedIn {
                    syncState = .failure(
                        requested,
                        "尚未登录或登录状态未生效。请确认购买所在站点是 FANZA 还是 DMM.com，在设置选择该站点后重新登录 DMM 账号并刷新。"
                    )
                } else {
                    syncState = .sample
                }
            } else {
                showFailureKeepingCache(
                    service: requested,
                    message: "\(summarize(primary, service: requested))；\(alternate.displayName) 尚未登录或登录状态未生效。请确认购买所在站点，在设置切换后重新登录并刷新。"
                )
            }

        case .ageVerificationRequired:
            showFailureKeepingCache(
                service: requested,
                message: "\(summarize(primary, service: requested))。读取 \(alternate.displayName) 前还需要先完成年龄确认：请在设置把「官方站点」切换为 \(alternate.displayName)，点「打开 DMM 官方网页」完成确认，再返回点「刷新已购列表」。"
            )

        case .unexpectedPage:
            showFailureKeepingCache(
                service: requested,
                message: "\(summarize(primary, service: requested))；\(alternate.displayName) 的官方页面跳转到了未预期的位置，暂时无法读取。"
            )

        case .failure(let message):
            showFailureKeepingCache(
                service: requested,
                message: "\(summarize(primary, service: requested))；读取 \(alternate.displayName) 失败：\(message)"
            )
        }
    }

    private func summarize(_ result: LibraryFetchResult, service: DMMService) -> String {
        switch result {
        case .success:
            return "\(service.displayName) 官方已购列表为空"
        case .notLoggedIn:
            return "\(service.displayName) 尚未登录或登录状态未生效"
        case .ageVerificationRequired:
            return "\(service.displayName) 需要先完成年龄确认"
        case .unexpectedPage:
            return "\(service.displayName) 的官方页面跳转到了未预期位置"
        case .failure(let message):
            return "读取 \(service.displayName) 失败：\(message)"
        }
    }

    private func mapRecords(_ records: [DMMLibraryRecord], service: DMMService) -> [PurchasedItem] {
        records.enumerated().compactMap { index, record in
            makeOfficialItem(record, index: index, service: service)
        }
    }

    private func applyOfficial(_ mapped: [PurchasedItem], service: DMMService) {
        cachedOfficialItems = mapped
        cachedService = service
        resolvedService = service
        items = mapped
        syncState = .official(service, mapped.count)
    }

    private func showFailureKeepingCache(service: DMMService, message: String) {
        if !cachedOfficialItems.isEmpty {
            items = cachedOfficialItems
            resolvedService = cachedService
        } else {
            items = sampleItems
            resolvedService = nil
        }
        syncState = .failure(service, message)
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
