import SwiftUI

/// 搜索第一版：在底部「搜索」标签内直接嵌入对应官方搜索／列表页，
/// 保留网页完整的关键词、类别、演员、厂商、系列与促销标签筛选。
struct SearchView: View {
    @AppStorage("preferredOfficialSite") private var selectedServiceRaw = "dmm"
    @StateObject private var browser = DMMBrowserController(
        homeURL: URL(string: "https://tv.dmm.com/vod/?id=age-check-gravure")!,
        autoConfirmsAdultGravure: true
    )
    @State private var didAppear = false
    @State private var morePage: OfficialItemPage?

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
                .overlay(alignment: .bottom) {
                    if let message = browser.translationMessage {
                        Text(message)
                            .font(.system(size: 13))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(Capsule().fill(Color.black.opacity(0.78)))
                            .padding(.horizontal, 18)
                            .padding(.bottom, 18)
                    }
                }
        }
        .background(Color.white)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    morePage = OfficialItemPage(url: searchURL)
                } label: {
                    Text(L10n.t("更多"))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .accessibilityHint(L10n.t("打开当前来源的官方完整页面"))
            }

            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 14) {
                    Button {
                        browser.translateVisiblePage()
                    } label: {
                        Text(browser.isTranslating ? L10n.t("翻译中…") : L10n.t("翻译"))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .disabled(browser.isTranslating)
                    .accessibilityLabel(L10n.t("将官方网页翻译为简体中文"))

                    Button {
                        browser.reload()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .accessibilityLabel(L10n.t("刷新当前官方页面"))
                }
            }
        }
        .appNavigationBar()
        .fullScreenCover(item: $morePage) { page in
            DMMWebScreen(title: L10n.t("更多"), url: page.url, autoConfirmsAdultGravure: selectedService == .dmm)
        }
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
