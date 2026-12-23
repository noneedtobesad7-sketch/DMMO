import SwiftUI

/// 搜索第一版：在底部「搜索」标签内直接嵌入对应官方搜索／列表页，
/// 保留网页完整的关键词、类别、演员、厂商、系列与促销标签筛选。
struct SearchView: View {
    @AppStorage("preferredOfficialSite") private var selectedServiceRaw = "dmm"
    @StateObject private var browser = DMMBrowserController(homeURL: URL(string: "https://tv.dmm.com/vod/?id=age-check-gravure")!)
    @State private var didAppear = false

    private var selectedService: DMMService {
        DMMService(rawValue: selectedServiceRaw) ?? .dmm
    }

    private var searchURL: URL {
        selectedService == .dmm
            ? URL(string: "https://tv.dmm.com/vod/?id=age-check-gravure")!
            : URL(string: "https://video.dmm.co.jp/av/list/")!
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker(L10n.t("搜索来源"), selection: $selectedServiceRaw) {
                ForEach(DMMService.allCases) { service in
                    Text(service.displayName).tag(service.rawValue)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color.white)

            DMMWebView(controller: browser)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.white)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Text(L10n.t("搜索"))
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .appNavigationBar()
        .onAppear {
            guard !didAppear else { return }
            didAppear = true
            browser.load(searchURL)
        }
        .onChange(of: selectedServiceRaw) { _, _ in
            browser.load(searchURL)
        }
    }
}
