import SwiftUI

struct RootView: View {
    @StateObject private var store = LibraryStore()
    @StateObject private var discovery = DiscoveryStore()
    @State private var selectedTab: AppTab = .purchased
    @AppStorage("appLanguage") private var appLanguageRaw = AppLanguage.simplifiedChinese.rawValue

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            Group {
                switch selectedTab {
                case .ranking:
                    NavigationStack {
                        RankingView()
                    }
                case .recommendations:
                    NavigationStack {
                        RecommendationsView()
                    }
                case .purchased:
                    NavigationStack {
                        PurchasedView()
                    }
                case .downloads:
                    NavigationStack {
                        DownloadsView()
                    }
                case .settings:
                    NavigationStack {
                        SettingsView()
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                AppTabBar(selection: $selectedTab)
            }
        }
        .environmentObject(store)
        .environmentObject(discovery)
        .preferredColorScheme(.light)
        .task {
            store.prepare()
        }
    }
}
