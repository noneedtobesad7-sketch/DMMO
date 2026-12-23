import SwiftUI

struct RootView: View {
    @StateObject private var store = LibraryStore()
    @State private var selectedTab: AppTab = .purchased
    @AppStorage("selectedService") private var selectedServiceRaw = "dmm"

    private var selectedService: DMMService {
        DMMService(rawValue: selectedServiceRaw) ?? .dmm
    }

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
            store.prepare(service: selectedService)
        }
        .onChange(of: selectedServiceRaw) { _, newValue in
            let service = DMMService(rawValue: newValue) ?? .dmm
            store.prepare(service: service)
        }
    }
}
