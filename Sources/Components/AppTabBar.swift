import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case ranking
    case recommendations
    case purchased
    case downloads
    case settings

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .ranking:
            return "chart.bar.fill"
        case .recommendations:
            return "sparkles"
        case .purchased:
            return "play.rectangle.fill"
        case .downloads:
            return "arrow.down.to.line"
        case .settings:
            return "gearshape.fill"
        }
    }

    var title: String {
        switch self {
        case .ranking: return L10n.t("排行")
        case .recommendations: return L10n.t("推荐")
        case .purchased: return L10n.t("已购")
        case .downloads: return L10n.t("下载")
        case .settings: return L10n.t("设置")
        }
    }
}

struct AppTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.appSeparator)
                .frame(height: 0.5)

            HStack(spacing: 0) {
                ForEach(AppTab.allCases) { tab in
                    Button {
                        selection = tab
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: tab.iconName)
                                .font(.system(size: 20, weight: .semibold))
                            Text(tab.title)
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundStyle(selection == tab ? Color.appBlue : Color.inactiveTab)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                        .padding(.bottom, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(tab.title)
                    .accessibilityAddTraits(selection == tab ? .isSelected : [])
                }
            }
            .padding(.horizontal, 24)
            .background(
                Color.tabBarBackground
                    .ignoresSafeArea(edges: .bottom)
            )
        }
    }
}
