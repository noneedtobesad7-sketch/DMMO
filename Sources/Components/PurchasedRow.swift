import SwiftUI

/// 已购、推荐和排行共用的商品行：左侧大封面，右侧标题、来源或价格。
struct PurchasedRow: View {
    let item: PurchasedItem
    let onOpenRemote: (URL) -> Void

    var body: some View {
        Button {
            if let sourceURL = item.sourceURL {
                onOpenRemote(sourceURL)
            }
        } label: {
            rowContent
        }
        .buttonStyle(.plain)
        .accessibilityHint(L10n.t("打开该作品的 DMM 官方页面"))
    }

    private var rowContent: some View {
        HStack(alignment: .top, spacing: 12) {
            thumbnail
                .frame(width: 132, height: 184)
                .clipShape(RoundedRectangle(cornerRadius: 4))

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 6) {
                    if !item.qualityBadge.isEmpty {
                        QualityBadge(text: item.qualityBadge)
                    }

                    Text(item.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.black)
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let price = formattedPrice {
                    Text(price)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color(red: 0.78, green: 0.16, blue: 0.12))
                } else if let service = item.sourceService {
                    Text(L10n.t(
                        "来自 \(service.displayName) 官方已购列表",
                        "\(service.displayName)の公式購入済み一覧から"
                    ))
                    .font(.system(size: 13))
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(2)
                }
            }
            .padding(.top, 2)

            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let thumbnailURL = item.thumbnailURL {
            RemoteThumbnailView(url: thumbnailURL, palette: item.palette, cropRightHalf: item.cropRightHalf)
                .overlay(alignment: .topLeading) {
                    if let rank = item.rank {
                        Text(L10n.t("第\(rank)名", "\(rank)位"))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.orange)
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                            .padding(6)
                    }
                }
        } else {
            RemoteThumbnailFallback(palette: item.palette)
                .overlay(alignment: .topLeading) {
                    if let rank = item.rank {
                        Text(L10n.t("第\(rank)名", "\(rank)位"))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.orange)
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                            .padding(6)
                    }
                }
        }
    }

    private var formattedPrice: String? {
        guard let priceYen = item.priceYen, priceYen >= 0 else { return nil }
        let number = NumberFormatter()
        number.numberStyle = .decimal
        number.locale = Locale(identifier: "ja_JP")
        let amount = number.string(from: NSNumber(value: priceYen)) ?? String(priceYen)
        return "\(amount)円" + (item.hasMultiplePrices ? "〜" : "")
    }
}
