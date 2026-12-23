import Foundation

/// The official DMM group sites that DMMO is allowed to display at top level.
enum DMMService: String, CaseIterable, Identifiable, Hashable {
    case dmm
    case fanza

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .dmm:
            return "DMM TV"
        case .fanza:
            return "FANZA动画"
        }
    }

    /// 设置里「官方站点」选项的短名称，只决定打开哪个官网主页。
    var officialSiteName: String {
        switch self {
        case .dmm: return "DMM"
        case .fanza: return "FANZA"
        }
    }

    /// 「打开 DMM 官方网页」按钮对应的官网主页。
    var officialHomeURL: URL {
        switch self {
        case .dmm: return URL(string: "https://www.dmm.com")!
        case .fanza: return URL(string: "https://www.dmm.co.jp/top")!
        }
    }

    /// DMM 官网自带的跨服务登录交换入口。
    static let fanzaSSOExchangeURL = URL(string: "https://www.dmm.com/service/-/exchange/=/?url=https%3A%2F%2Fwww.dmm.co.jp%2Ftop%2F")!

    var homeURL: URL {
        switch self {
        case .dmm:
            return URL(string: "https://tv.dmm.com/vod/")!
        case .fanza:
            return URL(string: "https://www.dmm.co.jp/")!
        }
    }

    /// Official account entry points. DMMO never renders its own credential form.
    var loginURL: URL {
        switch self {
        case .dmm:
            return URL(string: "https://accounts.dmm.com/service/login/password/")!
        case .fanza:
            // DMM 统一账号入口：与 DMM TV 共用同一登录流程，不再单独打开 FANZA 登录页。
            return URL(string: "https://accounts.dmm.com/service/login/password/")!
        }
    }

    /// 官方「已购商品」页面。FANZA 视频已迁到新版 video.dmm.co.jp；
    /// 旧 www.dmm.co.jp 的 digital mylibrary search 路由是搜索/推荐页，不能当已购列表。
    var libraryURL: URL {
        switch self {
        case .dmm:
            return URL(string: "https://tv.dmm.com/my/library/")!
        case .fanza:
            return URL(string: "https://video.dmm.co.jp/mylibrary/")!
        }
    }

    static func isOfficial(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http",
              let host = url.host?.lowercased()
        else {
            return false
        }

        return ["dmm.com", "dmm.co.jp"].contains { suffix in
            host == suffix || host.hasSuffix("." + suffix)
        }
    }
}
