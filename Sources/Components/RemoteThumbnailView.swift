import SwiftUI

/// 官方页面给出的封面地址。加载失败时退回渐变占位，不影响其他真实信息显示。
struct RemoteThumbnailView: View {
    let url: URL
    let palette: [Color]

    var body: some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(gradient)
            case .failure:
                fallback
            case .empty:
                ZStack {
                    fallback
                    ProgressView()
                        .tint(.white)
                }
            @unknown default:
                fallback
            }
        }
    }

    private var fallback: some View {
        RemoteThumbnailFallback(palette: palette)
    }

    private var gradient: LinearGradient {
        LinearGradient(
            colors: palette,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct RemoteThumbnailFallback: View {
    let palette: [Color]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: palette,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Image(systemName: "photo")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
        }
    }
}
