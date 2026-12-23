import SwiftUI

struct RootView: View {
    @StateObject private var store = LibraryStore()
    @StateObject private var discovery = DiscoveryStore()
    @StateObject private var sessionMonitor = SessionMonitor()
    @State private var selectedTab: AppTab = .purchased
    @State private var showExpiredLogin = false
    @Environment(\.scenePhase) private var scenePhase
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
                case .search:
                    NavigationStack {
                        SearchView()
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
            .overlay(alignment: .top) {
                if sessionMonitor.sessionExpired {
                    expiredSessionBanner
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
        }
        .environmentObject(store)
        .environmentObject(discovery)
        .preferredColorScheme(.light)
        .task {
            store.prepare()
        }
        .onChange(of: store.syncState) { _, state in
            if case .loaded(let dmmCount, let fanzaCount, _) = state, dmmCount + fanzaCount > 0 {
                sessionMonitor.noteLoggedIn()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { sessionMonitor.checkOnForeground() }
        }
        .fullScreenCover(isPresented: $showExpiredLogin, onDismiss: {
            store.syncPurchased()
        }) {
            DMMWebScreen(
                title: L10n.t("登录 DMM 账号"),
                url: DMMService.dmm.loginURL,
                closesOnLoginSuccess: true,
                savedAccount: AccountVault.load(),
                allowsTranslation: false
            )
        }
        .animation(.easeInOut(duration: 0.25), value: sessionMonitor.sessionExpired)
    }

    private var expiredSessionBanner: some View {
        HStack(alignment: .center, spacing: 11) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color.white)

            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.t("登录已过期"))
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.white)
                Text(L10n.t("DMM 登录状态已过期，请重新登录以继续读取。"))
                    .font(.system(size: 12))
                    .foregroundStyle(Color.white.opacity(0.94))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 4)

            Button {
                showExpiredLogin = true
            } label: {
                Text(L10n.t("重新登录"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(red: 0.72, green: 0.25, blue: 0.10))
                    .padding(.horizontal, 10)
                    .frame(height: 32)
                    .background(Capsule().fill(Color.white))
            }
            .buttonStyle(.plain)

            Button {
                sessionMonitor.dismissExpiredNotice()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.t("关闭"))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(red: 0.86, green: 0.31, blue: 0.12))
                .shadow(color: Color.black.opacity(0.22), radius: 10, y: 4)
        )
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }
}
