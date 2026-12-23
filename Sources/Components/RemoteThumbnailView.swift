import SwiftUI

/// 官方页面给出的封面地址。加载失败时退回渐变占位，不影响其他真实信息显示。
struct RemoteThumbnailView: View {
    let url: URL
    let palette: [Color]
    let cropRightHalf: Bool

    var body: some View {
        GeometryReader { geometry in
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    if cropRightHalf {
                        // FANZA 已购的 packageImage 是左右展开双面图：只取右半边正面封面。
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: geometry.size.width * 2, height: geometry.size.height)
                            .offset(x: -geometry.size.width)
                            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
                            .clipped()
                    } else {
                        // 推荐／排行／DMM TV 的封面本身就是竖版正面图，完整铺满，不能再裁一半。
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipped()
                    }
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
