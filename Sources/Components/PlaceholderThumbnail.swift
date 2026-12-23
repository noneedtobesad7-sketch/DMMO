import SwiftUI

struct PlaceholderThumbnail: View {
    let palette: [Color]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: palette,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Image(systemName: "play.rectangle.fill")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
        }
        .overlay(alignment: .bottomTrailing) {
            Text(L10n.t("示例"))
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(.white.opacity(0.7))
                .padding(4)
        }
    }
}

struct QualityBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .heavy))
            .foregroundStyle(Color.black)
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
            .background(Color.badgeYellow)
            .clipShape(RoundedRectangle(cornerRadius: 1))
    }
}
