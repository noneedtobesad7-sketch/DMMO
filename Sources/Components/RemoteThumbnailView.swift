import SwiftUI

/// 官方页面给出的封面地址。加载失败时退回渐变占位，不影响其他真实信息显示。
struct RemoteThumbnailView: View {
    let url: URL
    let palette: [Color]

    var body: some View {
        GeometryReader { geometry in
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    // DMM 的 packageImage 是左右展开的双面图。只取右半边的正面封面，
                    // 放大铺满竖框（类似 DMM VR 播放器的封面显示），不再留下大幅渐变留白。
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width * 2, height: geometry.size.height)
                        .offset(x: -geometry.size.width)
                        .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
                        .clipped()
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
    }

    private var fallback: some View {
        RemoteThumbnailFallback(palette: palette)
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
