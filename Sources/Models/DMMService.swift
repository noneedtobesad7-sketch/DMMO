import Foundation

/// The official DMM group sites that DMMO is allowed to display at top level.
enum DMMService: String, CaseIterable, Identifiable, Hashable {
    case fanza
    case dmm

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .dmm:
            return "DMM.com"
        case .fanza:
            return "FANZA"
        }
    }

    var other: DMMService {
        self == .dmm ? .fanza : .dmm
    }

    var homeURL: URL {
        switch self {
        case .dmm:
            return URL(string: "https://www.dmm.com/")!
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
            return URL(string: "https://accounts.dmm.co.jp/service/login/password/")!
        }
    }

    /// 官方「已购商品」页面（兼容新旧手机版路径）。只读页面本身展示的元数据。
    var libraryURL: URL {
        libraryURLs[0]
    }

    var libraryURLs: [URL] {
        switch self {
        case .dmm:
            return [
                URL(string: "https://www.dmm.com/digital/-/mylibrary/=/page=1/")!,
                URL(string: "https://www.dmm.com/digital/-/mylibrary/search/")!
            ]
        case .fanza:
            return [
                URL(string: "https://www.dmm.co.jp/digital/-/mylibrary/search/")!,
                URL(string: "https://www.dmm.co.jp/digital/-/mylibrary/=/page=1/")!
            ]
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
