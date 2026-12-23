import SwiftUI

struct PurchasedRow: View {
    @EnvironmentObject private var store: LibraryStore
    let item: PurchasedItem
    let onOpenRemote: (URL) -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Button {
                store.toggleFavorite(item.id)
            } label: {
                Image(systemName: item.isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(item.isFavorite ? Color.red : Color(red: 0.75, green: 0.75, blue: 0.77))
                    .frame(width: 28, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(item.isFavorite ? "取消收藏" : "加入收藏")

            if let sourceURL = item.sourceURL {
                Button {
                    onOpenRemote(sourceURL)
                } label: {
                    rowContent
                }
                .buttonStyle(.plain)
                .accessibilityHint("在 DMM 官方页面打开这件作品")
            } else {
                NavigationLink(value: item.id) {
                    rowContent
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var rowContent: some View {
        HStack(alignment: .top, spacing: 12) {
            thumbnail
                .frame(width: 84, height: 116)
                .clipShape(RoundedRectangle(cornerRadius: 2))

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top, spacing: 6) {
                    if !item.qualityBadge.isEmpty {
                        QualityBadge(text: item.qualityBadge)
                    }

                    Text(item.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.black)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(subtitleText)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(2)
            }
            .padding(.top, 2)

            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let thumbnailURL = item.thumbnailURL {
            RemoteThumbnailView(url: thumbnailURL, palette: item.palette)
        } else {
            PlaceholderThumbnail(palette: item.palette)
        }
    }

    private var subtitleText: String {
        if let detailText = item.detailText {
            return detailText
        }
        return item.isSample ? "观看期限：永久" : "来自官方已购列表"
    }
}
