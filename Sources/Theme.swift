import SwiftUI

extension Color {
    static let appBlue = Color(red: 0.039, green: 0.451, blue: 1.0)
    static let chipSelected = Color(red: 0.36, green: 0.36, blue: 0.37)
    static let sectionBackground = Color(red: 0.949, green: 0.949, blue: 0.969)
    static let appSeparator = Color(red: 0.82, green: 0.82, blue: 0.84)
    static let textSecondary = Color(red: 0.50, green: 0.50, blue: 0.52)
    static let badgeYellow = Color(red: 1.0, green: 0.84, blue: 0.15)
    static let tabBarBackground = Color(red: 0.96, green: 0.96, blue: 0.97)
    static let inactiveTab = Color(red: 0.38, green: 0.38, blue: 0.40)
}

extension View {
    /// 蓝色导航栏、白色标题和图标。
    func appNavigationBar() -> some View {
        self
            .toolbarBackground(Color.appBlue, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}
