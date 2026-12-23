import Foundation
import SwiftUI

private struct OfficialItemPage: Identifiable {
    let id = UUID()
    let url: URL
}

struct ViewingMethodView: View {
    let itemID: UUID

    @EnvironmentObject private var store: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var streamingQuality = ""
    @State private var downloadQuality = ""
    @State private var playbackSelection: PlaybackSelection?
    @State private var officialPage: OfficialItemPage?
    @State private var showDownloadAlert = false

    private var item: PurchasedItem? {
        store.items.first(where: { $0.id == itemID })
    }

    var body: some View {
        Group {
            if let item = item {
                content(for: item)
            } else {
                Text(L10n.t("未找到该作品"))
                    .foregroundStyle(Color.textSecondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    dismiss()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 20, weight: .semibold))
                        Text(L10n.t("选择观看方式"))
                            .font(.system(size: 23, weight: .bold))
                    }
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.t("返回"))
            }

            ToolbarItem(placement: .navigationBarTrailing) {
                if let item = item {
                    Button {
                        store.toggleFavorite(itemID)
                    } label: {
                        Image(systemName: item.isFavorite ? "heart.fill" : "heart")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(item.isFavorite ? L10n.t("取消收藏") : L10n.t("加入收藏"))
                }
            }
        }
        .appNavigationBar()
        .onAppear {
            guard let item = item else { return }
            if streamingQuality.isEmpty {
                streamingQuality = item.streamingQualities.first ?? ""
            }
            if downloadQuality.isEmpty {
                downloadQuality = item.downloadQualities.first ?? ""
            }
        }
        .fullScreenCover(item: $playbackSelection) { selection in
            PlayerView(selection: selection)
        }
        .fullScreenCover(item: $officialPage) { page in
            DMMWebScreen(title: L10n.t("官方观看页面"), url: page.url)
        }
        .alert(L10n.t("下载"), isPresented: $showDownloadAlert) {
            Button(L10n.t("好"), role: .cancel) {}
        } message: {
            Text(L10n.t("此原型尚未实现下载功能。"))
        }
    }

    @ViewBuilder
    private func content(for item: PurchasedItem) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                itemHeader(for: item)

                sectionHeader(L10n.t("在线播放"))
                streamingSection(for: item)

                sectionHeader(L10n.t("下载"))
                downloadSection(for: item)

                Color.clear
                    .frame(height: 24)
            }
        }
        .background(Color.white)
    }

    private func itemHeader(for item: PurchasedItem) -> some View {
        HStack(alignment: .top, spacing: 14) {
            thumbnail(for: item)
                .frame(width: 100, height: 138)
                .clipShape(RoundedRectangle(cornerRadius: 2))

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 6) {
                    QualityBadge(text: item.qualityBadge)

                    Text(item.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.black)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(L10n.t(
                    "时长：\(item.runtimeMinutes) 分钟",
                    "収録時間：\(item.runtimeMinutes)分"
                ))
                    .font(.system(size: 14))
                    .foregroundStyle(Color.textSecondary)

                Text(L10n.t("示例内容 · 非真实已购记录"))
                    .font(.system(size: 12))
                    .foregroundStyle(Color.textSecondary)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
    }

    @ViewBuilder
    private func streamingSection(for item: PurchasedItem) -> some View {
        if item.isSample {
            sampleStreamingSection(for: item)
        } else {
            officialStreamingSection(for: item)
        }
    }

    @ViewBuilder
    private func sampleStreamingSection(for item: PurchasedItem) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Menu {
                ForEach(item.streamingQualities, id: \.self) { quality in
                    Button(quality) {
                        streamingQuality = quality
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(streamingQuality.isEmpty ? (item.streamingQualities.first ?? "") : streamingQuality)
                        .font(.system(size: 18))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(Color.appBlue)
                .contentShape(Rectangle())
            }
            .accessibilityLabel(L10n.t("在线播放画质"))

            HStack(spacing: 10) {
                ForEach(1...item.partCount, id: \.self) { part in
                    Button {
                        playbackSelection = PlaybackSelection(
                            item: item,
                            part: part,
                            quality: streamingQuality.isEmpty
                                ? (item.streamingQualities.first ?? "")
                                : streamingQuality
                        )
                    } label: {
                        Text(L10n.t("第 \(part) 段", "パート \(part)"))
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.appBlue)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L10n.t(
                        "播放示例视频第 \(part) 段",
                        "サンプル動画のパート\(part)を再生"
                    ))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
    }

    @ViewBuilder
    private func downloadSection(for item: PurchasedItem) -> some View {
        if item.isSample {
            sampleDownloadSection(for: item)
        } else {
            officialDownloadSection(for: item)
        }
    }

    @ViewBuilder
    private func officialStreamingSection(for item: PurchasedItem) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "play.rectangle.fill")
                    .foregroundStyle(Color.appBlue)
                Text(L10n.t("官方网页播放"))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.black)
                Spacer(minLength: 0)
                if !item.qualityBadge.isEmpty {
                    QualityBadge(text: item.qualityBadge)
                }
            }

            Button {
                if let sourceURL = item.sourceURL {
                    officialPage = OfficialItemPage(url: sourceURL)
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                    Text(L10n.t("前往 DMM 官方页面观看"))
                        .font(.system(size: 17, weight: .semibold))
                }
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.appBlue)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.t("打开该作品的 DMM 官方页面"))

            Text(L10n.t("真实已购作品沿用样本界面的观看方式页，但实际播放、登录校验和 DRM 由 DMM 官方页面负责；应用内播放器只演示 Apple 示例视频。"))
                .font(.system(size: 13))
                .foregroundStyle(Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
    }

    @ViewBuilder
    private func officialDownloadSection(for item: PurchasedItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label {
                Text(L10n.t("真实作品的离线下载由 DMM 官方页面或官方 App 提供。"))
                    .font(.system(size: 15))
                    .foregroundStyle(Color.black)
            } icon: {
                Image(systemName: "info.circle")
                    .foregroundStyle(Color.appBlue)
            }

            Text(L10n.t("此原型不下载真实作品，也不会把官方内容交给应用内演示播放器。"))
                .font(.system(size: 13))
                .foregroundStyle(Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
    }

    @ViewBuilder
    private func sampleDownloadSection(for item: PurchasedItem) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Menu {
                ForEach(item.downloadQualities, id: \.self) { quality in
                    Button(quality) {
                        downloadQuality = quality
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(downloadQuality.isEmpty ? (item.downloadQualities.first ?? "") : downloadQuality)
                        .font(.system(size: 18))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(Color.appBlue)
                .contentShape(Rectangle())
            }
            .accessibilityLabel(L10n.t("下载画质"))

            HStack(alignment: .top, spacing: 10) {
                ForEach(0..<item.downloadSizesMB.count, id: \.self) { index in
                    VStack(spacing: 6) {
                        Button {
                            showDownloadAlert = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.down.circle")
                                    .font(.system(size: 20, weight: .semibold))
                                Text(L10n.t("第 \(index + 1) 段", "パート \(index + 1)"))
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .foregroundStyle(Color.appBlue)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color.appBlue, lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L10n.t(
                            "下载第 \(index + 1) 段，示例占位",
                            "パート\(index + 1)をダウンロード（サンプル表示）"
                        ))

                        Text(L10n.t(
                            "约 \(item.downloadSizesMB[index]) MB",
                            "約\(item.downloadSizesMB[index]) MB"
                        ))
                            .font(.system(size: 12))
                            .foregroundStyle(Color.textSecondary)
                    }
                }
            }

            Text(L10n.t("下载按钮仅为原型占位，不会实际下载。"))
                .font(.system(size: 12))
                .foregroundStyle(Color.textSecondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
    }

    @ViewBuilder
    private func thumbnail(for item: PurchasedItem) -> some View {
        if let url = item.thumbnailURL {
            RemoteThumbnailView(url: url, palette: item.palette)
        } else {
            PlaceholderThumbnail(palette: item.palette)
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 17, weight: .regular))
            .foregroundStyle(Color.black)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .frame(height: 44)
            .background(Color.sectionBackground)
    }
}
