import Foundation
import SwiftUI

struct SettingsView: View {
    private enum WebSheet: String, Identifiable {
        case login
        case officialSite

        var id: String { rawValue }
    }

    @AppStorage("searchDataFetched") private var searchDataFetched = false
    @AppStorage("passcodeEnabled") private var passcodeEnabled = false
    @AppStorage("faceIDEnabled") private var faceIDEnabled = false
    @AppStorage("wifiOnlyStreaming") private var wifiOnlyStreaming = true
    @AppStorage("wifiOnlyDownload") private var wifiOnlyDownload = true
    @AppStorage("playbackBehavior") private var playbackBehavior = "每次询问"
    @AppStorage("selectedService") private var selectedServiceRaw = "fanza"
    @EnvironmentObject private var store: LibraryStore

    @State private var showResetAlert = false
    @State private var showPlaybackOptions = false
    @State private var activeWebSheet: WebSheet?

    private var selectedService: DMMService {
        DMMService(rawValue: selectedServiceRaw) ?? .fanza
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                sectionHeader("DMM 账号")

                Button {
                    activeWebSheet = .login
                } label: {
                    actionRow(
                        title: "登录 DMM 账号",
                        subtitle: "打开 DMM 官方登录页面"
                    )
                }
                .buttonStyle(.plain)
                .accessibilityHint("全屏打开 DMM 官方登录页面")

                separator

                Button {
                    activeWebSheet = .officialSite
                } label: {
                    actionRow(
                        title: "打开 DMM 官方网页",
                        subtitle: "在官方页面查看已购等账号内容"
                    )
                }
                .buttonStyle(.plain)
                .accessibilityHint("全屏打开 DMM 官方站点")

                separator

                Button {
                    store.syncPurchased(service: selectedService)
                } label: {
                    actionRow(
                        title: "刷新已购列表",
                        subtitle: "登录后读取官方已购内容并更新样本界面"
                    )
                }
                .buttonStyle(.plain)
                .accessibilityHint("从 DMM 官方已购页面读取作品并显示在已购页")

                separator

                officialSitePicker

                footnote("登录在 DMM 官方页面完成，DMMO 不读取或自行保存账号密码。默认站点是 FANZA；登录返回后会自动读取已购列表，当前站点没有结果时会继续检查另一个站点，也可点「刷新已购列表」。未登录或读取失败时，已购页仍显示样本内容。封面、标题和作品的点击访问均来自 DMM 官方页面，真实播放由官方网页处理。")

                sectionHeader("基本设置")

                Button {
                    searchDataFetched = true
                } label: {
                    row(
                        title: "获取全部搜索数据",
                        subtitle: searchDataFetched ? "已获取" : "未获取"
                    ) {
                        chevron
                    }
                }
                .buttonStyle(.plain)

                separator

                toggleRow(title: "密码锁", isOn: $passcodeEnabled)
                separator

                toggleRow(title: "面容 ID", isOn: $faceIDEnabled, isDisabled: true)
                separator

                toggleRow(title: "仅 Wi-Fi 下在线播放", isOn: $wifiOnlyStreaming)
                separator

                toggleRow(title: "仅 Wi-Fi 下下载", isOn: $wifiOnlyDownload)
                separator

                infoRow(title: "可用空间", value: freeSpaceText)

                sectionHeader("播放设置")

                Button {
                    showResetAlert = true
                } label: {
                    row(
                        title: "重置播放器设置",
                        subtitle: "恢复各项设置的初始值"
                    ) {
                        chevron
                    }
                }
                .buttonStyle(.plain)

                separator

                Button {
                    showPlaybackOptions = true
                } label: {
                    row(
                        title: "操作方式设置",
                        subtitle: "设置播放时的操作方式"
                    ) {
                        Text(playbackBehavior)
                            .font(.system(size: 14))
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                .buttonStyle(.plain)

                footnote("这是从 DMM 风格界面原型沿用下来的设置页。样本列表、下载和播放相关的开关仅用于演示界面；真正的 DMM 页面在「DMM 账号」中打开。")

                Color.clear
                    .frame(height: 16)
            }
        }
        .background(Color.white)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Text("设置")
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .appNavigationBar()
        .alert("播放器设置已重置", isPresented: $showResetAlert) {
            Button("好", role: .cancel) {}
        }
        .confirmationDialog(
            "操作方式设置",
            isPresented: $showPlaybackOptions,
            titleVisibility: .visible
        ) {
            Button("每次询问") {
                playbackBehavior = "每次询问"
            }
            Button("始终在线播放") {
                playbackBehavior = "始终在线播放"
            }
            Button("始终下载播放") {
                playbackBehavior = "始终下载播放"
            }
            Button("取消", role: .cancel) {}
        }
        .fullScreenCover(item: $activeWebSheet, onDismiss: {
            // 登录完成或完成官方年龄确认后，刷新已购页。
            store.syncPurchased(service: selectedService)
        }) { sheet in
            switch sheet {
            case .login:
                DMMWebScreen(title: "登录 DMM 账号", url: selectedService.loginURL)
            case .officialSite:
                DMMWebScreen(title: "DMM 官方网页", url: selectedService.homeURL)
            }
        }
    }

    private var officialSitePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("官方站点")
                .font(.system(size: 16))
                .foregroundStyle(Color.black)

            Picker("官方站点", selection: $selectedServiceRaw) {
                ForEach(DMMService.allCases) { service in
                    Text(service.displayName).tag(service.rawValue)
                }
            }
            .pickerStyle(.segmented)
            .tint(Color.appBlue)

            Text("在「登录 DMM 账号」或「打开 DMM 官方网页」时使用。")
                .font(.system(size: 13))
                .foregroundStyle(Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
    }

    private var separator: some View {
        Rectangle()
            .fill(Color.appSeparator)
            .frame(height: 0.5)
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Color.textSecondary)
    }

    private func actionRow(title: String, subtitle: String) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 17))
                    .foregroundStyle(Color.black)
                    .multilineTextAlignment(.leading)

                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.leading)
            }

            Spacer(minLength: 8)
            chevron
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 64)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .background(Color.white)
    }

    private func footnote(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundStyle(Color.textSecondary)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 16)
            .background(Color.white)
    }

    private var freeSpaceText: String {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        guard
            let values = try? url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]),
            let capacity = values.volumeAvailableCapacityForImportantUsage
        else {
            return "—"
        }

        let gigabytes = Double(capacity) / 1_073_741_824.0
        return String(format: "%.2f GB", gigabytes)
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

    private func row<Accessory: View>(
        title: String,
        subtitle: String? = nil,
        @ViewBuilder accessory: () -> Accessory
    ) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 17))
                    .foregroundStyle(Color.black)

                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(Color.textSecondary)
                }
            }

            Spacer(minLength: 8)
            accessory()
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 56)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .background(Color.white)
    }

    private func toggleRow(
        title: String,
        isOn: Binding<Bool>,
        isDisabled: Bool = false
    ) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 17))
                .foregroundStyle(Color.black)

            Spacer(minLength: 8)

            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(Color.appBlue)
                .disabled(isDisabled)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 56)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
    }

    private func infoRow(title: String, value: String) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 17))
                .foregroundStyle(Color.black)

            Spacer(minLength: 8)

            Text(value)
                .font(.system(size: 17))
                .foregroundStyle(Color.textSecondary)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 56)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
    }
}
