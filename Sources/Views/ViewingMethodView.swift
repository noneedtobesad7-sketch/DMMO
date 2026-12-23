import Foundation
import SwiftUI

struct ViewingMethodView: View {
    let itemID: UUID

    @EnvironmentObject private var store: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var streamingQuality = ""
    @State private var downloadQuality = ""
    @State private var playbackSelection: PlaybackSelection?
    @State private var showDownloadAlert = false

    private var item: PurchasedItem? {
        store.items.first(where: { $0.id == itemID })
    }

    var body: some View {
        Group {
            if let item = item {
                content(for: item)
            } else {
                Text("未找到该作品")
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
                        Text("选择观看方式")
                            .font(.system(size: 23, weight: .bold))
                    }
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("返回")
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
                    .accessibilityLabel(item.isFavorite ? "取消收藏" : "加入收藏")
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
        .alert("下载", isPresented: $showDownloadAlert) {
            Button("好", role: .cancel) {}
        } message: {
            Text("此原型尚未实现下载功能。")
        }
    }

    @ViewBuilder
    private func content(for item: PurchasedItem) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                itemHeader(for: item)

                sectionHeader("在线播放")
                streamingSection(for: item)

                sectionHeader("下载")
                downloadSection(for: item)

                Color.clear
                    .frame(height: 24)
            }
        }
        .background(Color.white)
    }

    private func itemHeader(for item: PurchasedItem) -> some View {
        HStack(alignment: .top, spacing: 14) {
            PlaceholderThumbnail(palette: item.palette)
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

                Text("时长：\(item.runtimeMinutes) 分钟")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.textSecondary)

                Text("示例内容 · 非真实已购记录")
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
            .accessibilityLabel("在线播放画质")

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
                        Text("第 \(part) 段")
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
                    .accessibilityLabel("播放示例视频第 \(part) 段")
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
            .accessibilityLabel("下载画质")

            HStack(alignment: .top, spacing: 10) {
                ForEach(0..<item.downloadSizesMB.count, id: \.self) { index in
                    VStack(spacing: 6) {
                        Button {
                            showDownloadAlert = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.down.circle")
                                    .font(.system(size: 20, weight: .semibold))
                                Text("第 \(index + 1) 段")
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
                        .accessibilityLabel("下载第 \(index + 1) 段，示例占位")

                        Text("约 \(item.downloadSizesMB[index]) MB")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.textSecondary)
                    }
                }
            }

            Text("下载按钮仅为原型占位，不会实际下载。")
                .font(.system(size: 12))
                .foregroundStyle(Color.textSecondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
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
