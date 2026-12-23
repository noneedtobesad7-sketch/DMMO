import SwiftUI

/// 搜索第一版：来源切换后进入对应官方搜索／列表页，先完整沿用网页的标签、类别与筛选能力。
struct SearchView: View {
    @AppStorage("preferredOfficialSite") private var selectedServiceRaw = "dmm"
    @State private var officialPage: OfficialItemPage?

    private var selectedService: DMMService {
        DMMService(rawValue: selectedServiceRaw) ?? .dmm
    }

    private var searchURL: URL {
        selectedService == .dmm
            ? URL(string: "https://tv.dmm.com/vod/list/")!
            : URL(string: "https://video.dmm.co.jp/av/list/")!
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(L10n.t("选择要搜索的官方站点"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.black)

                Picker(L10n.t("搜索来源"), selection: $selectedServiceRaw) {
                    ForEach(DMMService.allCases) { service in
                        Text(service.displayName).tag(service.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .tint(Color.appBlue)

                Text(L10n.t("第一版搜索先使用官方网页的搜索与筛选，支持关键词、类别、演员、厂商、系列、促销等官方标签。"))
                    .font(.system(size: 14))
                    .foregroundStyle(Color.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    officialPage = OfficialItemPage(url: searchURL)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                        Text(L10n.t("打开官方搜索页"))
                            .font(.system(size: 17, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.appBlue))
                }
                .buttonStyle(.plain)

                Text(L10n.t("进入官方页面后，在搜索框输入关键词，并使用页面上的标签／类别进行筛选。"))
                    .font(.system(size: 13))
                    .foregroundStyle(Color.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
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
        .fullScreenCover(item: $officialPage) { page in
            DMMWebScreen(title: L10n.t("官方搜索"), url: page.url)
        }
    }
}
