import SwiftUI

struct RecommendationsView: View {
    @EnvironmentObject private var discovery: DiscoveryStore
    @State private var officialPage: OfficialItemPage?

    var body: some View {
        DiscoveryFeedScreen(
            title: L10n.t("推荐"),
            subtitle: L10n.t("和你喜好相似的人正在看的商品"),
            feed: .recommendations,
            state: discovery.recommendations,
            loadingText: L10n.t("正在读取官方推荐…"),
            refreshLabel: L10n.t("刷新推荐"),
            onRefresh: { discovery.loadRecommendations(force: true) },
            onOpen: { officialPage = OfficialItemPage(url: $0) }
        )
        .onAppear {
            discovery.loadRecommendations()
        }
        .fullScreenCover(item: $officialPage) { page in
            DMMWebScreen(title: L10n.t("官方观看页面"), url: page.url)
        }
    }
}

struct RankingView: View {
    @EnvironmentObject private var discovery: DiscoveryStore
    @State private var officialPage: OfficialItemPage?

    var body: some View {
        DiscoveryFeedScreen(
            title: L10n.t("排行"),
            subtitle: L10n.t("FANZA 视频实时热销排行 · 前 40 名"),
            feed: .ranking,
            state: discovery.ranking,
            loadingText: L10n.t("正在读取官方排行…"),
            refreshLabel: L10n.t("刷新排行"),
            onRefresh: { discovery.loadRanking(force: true) },
            onOpen: { officialPage = OfficialItemPage(url: $0) }
        )
        .onAppear {
            discovery.loadRanking()
        }
        .fullScreenCover(item: $officialPage) { page in
            DMMWebScreen(title: L10n.t("官方观看页面"), url: page.url)
        }
    }
}

private struct DiscoveryFeedScreen: View {
    let title: String
    let subtitle: String
    let feed: DiscoveryKind
    let state: DiscoveryFeedState
    let loadingText: String
    let refreshLabel: String
    let onRefresh: () -> Void
    let onOpen: (URL) -> Void
    @State private var selectedService: DMMService = .fanza
    @State private var morePage: OfficialItemPage?

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Text(title)
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(Color.black)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.top, 12)

                Text(selectedSubtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.sectionBackground)

                serviceTabs

                content
            }
        }
        .background(Color.white)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    morePage = OfficialItemPage(url: moreURL)
                } label: {
                    Text(L10n.t("更多"))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .accessibilityHint(L10n.t("打开当前来源的官方完整页面"))
            }

            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: onRefresh) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .accessibilityLabel(refreshLabel)
            }
        }
        .appNavigationBar()
        .fullScreenCover(item: $morePage) { page in
            DMMWebScreen(title: L10n.t("更多"), url: page.url, autoConfirmsAdultGravure: selectedService == .dmm)
        }
    }

    private var serviceTabs: some View {
        HStack(spacing: 0) {
            ForEach(DMMService.allCases) { service in
                Button {
                    selectedService = service
                } label: {
                    VStack(spacing: 0) {
                        Text(service.displayName)
                            .font(.system(size: 17, weight: selectedService == service ? .semibold : .regular))
                            .foregroundStyle(selectedService == service ? Color.appBlue : Color.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)

                        Rectangle()
                            .fill(selectedService == service ? Color.appBlue : Color.clear)
                            .frame(height: 2)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.appSeparator)
                .frame(height: 0.5)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .idle, .loading:
            VStack(spacing: 12) {
                ProgressView()
                    .tint(Color.appBlue)
                Text(loadingText)
                    .font(.system(size: 14))
                    .foregroundStyle(Color.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 56)

        case .loaded(let items):
            let visibleItems = items.filter { $0.sourceService == selectedService }
            if visibleItems.isEmpty {
                Text(L10n.t("暂时没有可显示的作品。"))
                    .font(.system(size: 15))
                    .foregroundStyle(Color.textSecondary)
                    .padding(.top, 48)
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(visibleItems) { item in
                        PurchasedRow(item: item, onOpenRemote: onOpen)
                        Rectangle()
                            .fill(Color.appSeparator)
                            .frame(height: 0.5)
                            .padding(.leading, 16)
                    }
                }
            }

        case .failed(let message):
            VStack(spacing: 14) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(Color.orange)
                Text(message)
                    .font(.system(size: 14))
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button(L10n.t("重试")) {
                    onRefresh()
                }
                .font(.system(size: 15, weight: .semibold))
                .padding(.horizontal, 22)
                .frame(height: 40)
                .foregroundStyle(.white)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.appBlue))
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 28)
            .padding(.top, 48)
        }
    }

    private var moreURL: URL {
        switch (feed, selectedService) {
        case (.ranking, .dmm):
            return URL(string: "https://tv.dmm.com/vod/restrict/list/?viewing_types=PPV&sort=RANK")!
        case (.ranking, .fanza):
            return URL(string: "https://video.dmm.co.jp/av/ranking/?term=realtime")!
        case (.recommendations, .dmm):
            return URL(string: "https://tv.dmm.com/vod/restrict/ranking/")!
        default:
            return URL(string: "https://video.dmm.co.jp/av/list/?sort=recommended")!
        }
    }

    private var selectedSubtitle: String {
        switch (feed, selectedService) {
        case (.ranking, .dmm):
            return L10n.t("DMM TV 畅销排行（PPV · 按销量 RANK）")
        case (.ranking, .fanza):
            return L10n.t("FANZA 视频实时热销排行 · 前 40 名")
        case (.recommendations, .dmm):
            return L10n.t("DMM TV 收视排行")
        default:
            return L10n.t("和你喜好相似的人正在看的商品")
        }
    }
}
