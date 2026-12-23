import SwiftUI

extension Color {
    static let appBlue = Color(red: 0.039, green: 0.451, blue: 1.0)
    static let sectionBackground = Color(red: 0.949, green: 0.949, blue: 0.969)
    static let appSeparator = Color(red: 0.82, green: 0.82, blue: 0.84)
    static let textSecondary = Color(red: 0.42, green: 0.42, blue: 0.46)
    static let tabBarBackground = Color(red: 0.96, green: 0.96, blue: 0.97)
    static let inactiveTab = Color(red: 0.38, green: 0.38, blue: 0.40)
}

extension View {
    /// Blue navigation bar with white title and glyphs.
    func appNavigationBar() -> some View {
        self
            .toolbarBackground(Color.appBlue, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}
