import Foundation
import SwiftUI

struct OfficialItemPage: Identifiable {
    let id = UUID()
    let url: URL
}

struct PurchasedView: View {
    @EnvironmentObject private var store: LibraryStore

    @State private var selectedService: DMMService = .dmm
    @State private var selectedFilter: LibraryFilter = .all
    @State private var searchText = ""
    @State private var isSearching = false
    @State private var sortOrder: SortOrder = .purchaseOrder
    @State private var officialPage: OfficialItemPage?

    private var filteredItems: [PurchasedItem] {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        let filtered = store.items.filter { item in
            guard item.sourceService == selectedService else { return false }

            let matchesFilter: Bool
            switch selectedFilter {
            case .all:
                matchesFilter = true
            case .myList:
                matchesFilter = item.isInMyList
            case .favorites:
                matchesFilter = item.isFavorite
            case .history:
                matchesFilter = item.isInHistory
            }

            let matchesSearch = trimmed.isEmpty || item.title.localizedCaseInsensitiveContains(trimmed)
            return matchesFilter && matchesSearch
        }

        switch sortOrder {
        case .purchaseOrder:
            return filtered
        case .title:
            return filtered.sorted {
                $0.title.localizedCompare($1.title) == .orderedAscending
            }
        case .runtime:
            return filtered.sorted {
                $0.runtimeMinutes > $1.runtimeMinutes
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if isSearching {
                    searchBar
                }

                syncBanner
                categoryTabs
                filterChips
                itemCountRow

                Rectangle()
                    .fill(Color.appSeparator)
                    .frame(height: 0.5)

                if filteredItems.isEmpty {
                    Text(L10n.t("暂无符合条件的商品。"))
                        .font(.system(size: 15))
                        .foregroundStyle(Color.textSecondary)
                        .padding(.top, 48)
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(filteredItems) { item in
                            PurchasedRow(item: item) { url in
                                officialPage = OfficialItemPage(url: url)
                            }

                            Rectangle()
                                .fill(Color.appSeparator)
                                .frame(height: 0.5)
                                .padding(.leading, 16)
                        }
                    }
                }
            }
            .padding(.bottom, 24)
        }
        .background(Color.white)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    store.syncPurchased()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .accessibilityLabel(L10n.t("刷新已购列表"))
            }

            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button {
                    isSearching.toggle()
                    if !isSearching {
                        searchText = ""
                    }
                } label: {
                    Image(systemName: isSearching ? "xmark" : "magnifyingglass")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .accessibilityLabel(isSearching ? L10n.t("关闭搜索") : L10n.t("搜索"))

                Menu {
                    ForEach(SortOrder.allCases) { order in
                        Button {
                            sortOrder = order
                        } label: {
                            if sortOrder == order {
                                Label(order.displayName, systemImage: "checkmark")
                            } else {
                                Text(order.displayName)
                            }
                        }
                    }
                } label: {
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .accessibilityLabel(L10n.t("排序"))
            }
        }
        .appNavigationBar()
        .fullScreenCover(item: $officialPage) { page in
            DMMWebScreen(title: L10n.t("官方观看页面"), url: page.url)
        }
    }

    @ViewBuilder
    private var syncBanner: some View {
        switch store.syncState {
        case .idle:
            bannerRow(
                icon: "info.circle",
                text: L10n.t("尚未登录或没有已购内容。请在「设置」登录 DMM 账号后刷新。"),
                tint: Color.textSecondary
            )

        case .loading:
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                    .tint(Color.appBlue)
                Text(L10n.t("正在同时读取 DMM TV 与 FANZA动画的官方已购列表…"))
                    .font(.system(size: 13))
                    .foregroundStyle(Color.textSecondary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.sectionBackground)

        case .loaded(let dmmCount, let fanzaCount, let notice):
            let summary = L10n.t(
                "已同时检查官方已购列表：DMM TV \(dmmCount) 件 · FANZA动画 \(fanzaCount) 件。点击作品直接打开官方已购详情。",
                "公式の購入済み一覧を同時に確認：DMM TV \(dmmCount)件・FANZA動画 \(fanzaCount)件。作品をタップすると公式の購入済み詳細を直接開きます。"
            )
            if let notice {
                bannerRow(
                    icon: "exclamationmark.triangle.fill",
                    text: summary + "\n" + notice,
                    tint: Color.orange
                )
            } else {
                bannerRow(
                    icon: "checkmark.circle.fill",
                    text: summary,
                    tint: Color.appBlue
                )
            }

        case .failure(let message):
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(Color.orange)
                VStack(alignment: .leading, spacing: 6) {
                    Text(message)
                        .font(.system(size: 13))
                        .foregroundStyle(Color.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button(L10n.t("重试")) {
                        store.syncPurchased()
                    }
                    .font(.system(size: 13, weight: .semibold))
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.sectionBackground)
        }
    }

    private func bannerRow(icon: String, text: String, tint: Color) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.sectionBackground)
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color.textSecondary)

            TextField(L10n.t("搜索标题"), text: $searchText)
                .font(.system(size: 16))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.textSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("清空搜索内容"))
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.sectionBackground)
        )
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    private var categoryTabs: some View {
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
                            .padding(.vertical, 14)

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

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(LibraryFilter.allCases) { filter in
                    Button {
                        selectedFilter = filter
                    } label: {
                        Text(filter.displayName)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(selectedFilter == filter ? Color.white : Color.textSecondary)
                            .fixedSize()
                            .padding(.horizontal, 8)
                            .padding(.vertical, 7)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(selectedFilter == filter ? Color.chipSelected : Color.white)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(
                                        selectedFilter == filter ? Color.clear : Color.appSeparator,
                                        lineWidth: 1
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
        }
    }

    private var itemCountRow: some View {
        HStack {
            Text(L10n.t("商品数：\(filteredItems.count)", "商品数：\(filteredItems.count)"))
                .font(.system(size: 16))
                .foregroundStyle(Color.textSecondary)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }
}
