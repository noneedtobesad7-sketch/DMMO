import SwiftUI

struct RootView: View {
    @AppStorage("selectedService") private var selectedServiceRaw = "dmm"
    @StateObject private var browser: DMMBrowserController
    @State private var selectedTab: AppTab = .browse

    init() {
        let stored = UserDefaults.standard.string(forKey: "selectedService") ?? "dmm"
        let service = DMMService(rawValue: stored) ?? .dmm
        _browser = StateObject(wrappedValue: DMMBrowserController(homeURL: service.homeURL))
    }

    private var selectedService: DMMService {
        DMMService(rawValue: selectedServiceRaw) ?? .dmm
    }

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            Group {
                switch selectedTab {
                case .browse:
                    NavigationStack {
                        BrowserScreen(browser: browser)
                    }
                case .settings:
                    NavigationStack {
                        SettingsScreen(browser: browser)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                AppTabBar(selection: $selectedTab)
            }
        }
        .onChange(of: selectedServiceRaw) { _, newValue in
            guard let service = DMMService(rawValue: newValue) else { return }
            browser.openService(service)
        }
    }
}
