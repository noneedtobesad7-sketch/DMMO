import SwiftUI

struct RootView: View {
    @StateObject private var store = LibraryStore()
    @State private var selectedTab: AppTab = .purchased
    @AppStorage("appLanguage") private var appLanguageRaw = AppLanguage.simplifiedChinese.rawValue

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            Group {
                switch selectedTab {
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
        .preferredColorScheme(.light)
        .task {
            store.prepare()
        }
        .onChange(of: appLanguageRaw) { _, _ in
            store.refreshSampleLocalization()
        }
    }
}
