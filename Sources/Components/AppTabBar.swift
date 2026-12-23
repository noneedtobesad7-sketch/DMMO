import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case browse = "閲覧"
    case settings = "設定"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .browse:
            return "play.rectangle.fill"
        case .settings:
            return "gearshape.fill"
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
                            Text(tab.rawValue)
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundStyle(selection == tab ? Color.appBlue : Color.inactiveTab)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                        .padding(.bottom, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(tab.rawValue)
                    .accessibilityAddTraits(selection == tab ? .isSelected : [])
                }
            }
            .padding(.horizontal, 32)
            .background(
                Color.tabBarBackground
                    .ignoresSafeArea(edges: .bottom)
            )
        }
    }
}
