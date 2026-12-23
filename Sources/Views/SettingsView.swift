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
    @AppStorage("playbackBehaviorV2") private var playbackBehavior = "ask"
    @AppStorage("preferredOfficialSite") private var selectedServiceRaw = "dmm"
    @AppStorage("appLanguage") private var appLanguageRaw = AppLanguage.simplifiedChinese.rawValue
    @EnvironmentObject private var store: LibraryStore

    @State private var showResetAlert = false
    @State private var showPlaybackOptions = false
    @State private var activeWebSheet: WebSheet?

    private var selectedService: DMMService {
        DMMService(rawValue: selectedServiceRaw) ?? .dmm
    }

    private var playbackBehaviorText: String {
        switch playbackBehavior {
        case "stream":
            return L10n.t("始终在线播放")
        case "download":
            return L10n.t("始终下载播放")
        default:
            return L10n.t("每次询问")
        }
    }

    private var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
        return "\(version) (\(build))"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                sectionHeader(L10n.t("DMM 账号"))

                Button {
                    activeWebSheet = .login
                } label: {
                    actionRow(
                        title: L10n.t("登录 DMM 账号"),
                        subtitle: L10n.t("登录一次 DMM 账号，供 DMM TV 与 FANZA 共用")
                    )
                }
                .buttonStyle(.plain)
                .accessibilityHint(L10n.t("全屏打开 DMM 官方登录页面"))

                separator

                Button {
                    activeWebSheet = .officialSite
                } label: {
                    actionRow(
                        title: L10n.t("打开 DMM 官方网页"),
                        subtitle: L10n.t("查看当前站点的官方已购页面", "現在の公式購入済みページを確認する")
                    )
                }
                .buttonStyle(.plain)
                .accessibilityHint(L10n.t("全屏打开 DMM 官方站点"))

                separator

                Button {
                    store.syncPurchased()
                } label: {
                    actionRow(
                        title: L10n.t("刷新已购列表"),
                        subtitle: L10n.t("重新读取 DMM TV 与 FANZA动画的官方已购内容")
                    )
                }
                .buttonStyle(.plain)
                .accessibilityHint(L10n.t("从 DMM 官方已购页面读取作品并显示在已购页"))

                separator

                officialSitePicker

                footnote(L10n.t(
                    "登录在 DMM 官方页面完成，DMMO 不读取或自行保存账号密码。统一使用 DMM 账号登录，登录返回后同时刷新 DMM TV 与 FANZA动画的已购。这里的「官方站点」只决定「打开 DMM 官方网页」进入哪一边。若某一边提示未登录或需要年龄确认，请先在该官方站点完成确认，再返回刷新。",
                    "ログインはDMM公式ページで行い、DMMOはパスワードを読み取ったり保存したりしません。DMMアカウントで一度ログインし、戻るとDMM TVとFANZA動画の購入済みを同時に更新します。「公式サイト」は「DMM公式ページを開く」の行き先だけを決めます。未ログインや年齢確認が必要と表示された場合は、その公式サイトで確認してから更新してください。"
                ))

                sectionHeader(L10n.t("语言"))
                languagePicker
                footnote(L10n.t("界面语言只影响 DMMO 自己绘制的文字；DMM 官方网页内容由 DMM 决定。"))

                sectionHeader(L10n.t("关于"))
                infoRow(title: L10n.t("版本"), value: versionText)
                footnote(L10n.t("非官方个人网页客户端原型。DMMO 不读取或保存账号密码，不提供 DRM 解密、真实内容下载或投屏。"))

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
                Text(L10n.t("设置"))
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .appNavigationBar()
        .alert(L10n.t("播放器设置已重置"), isPresented: $showResetAlert) {
            Button(L10n.t("好"), role: .cancel) {}
        }
        .confirmationDialog(
            L10n.t("操作方式设置"),
            isPresented: $showPlaybackOptions,
            titleVisibility: .visible
        ) {
            Button(L10n.t("每次询问")) {
                playbackBehavior = "ask"
            }
            Button(L10n.t("始终在线播放")) {
                playbackBehavior = "stream"
            }
            Button(L10n.t("始终下载播放")) {
                playbackBehavior = "download"
            }
            Button(L10n.t("取消"), role: .cancel) {}
        }
        .fullScreenCover(item: $activeWebSheet, onDismiss: {
            // 登录完成或完成官方年龄确认后，刷新已购页。
            store.syncPurchased()
        }) { sheet in
            switch sheet {
            case .login:
                DMMWebScreen(
                    title: L10n.t("登录 DMM 账号"),
                    url: selectedService.loginURL,
                    closesOnLoginSuccess: true
                )
            case .officialSite:
                DMMWebScreen(title: L10n.t("DMM 官方已购"), url: selectedService.libraryURL)
            }
        }
    }

    private var officialSitePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t("官方站点"))
                .font(.system(size: 16))
                .foregroundStyle(Color.black)

            Picker(L10n.t("官方站点"), selection: $selectedServiceRaw) {
                ForEach(DMMService.allCases) { service in
                    Text(service.displayName).tag(service.rawValue)
                }
            }
            .pickerStyle(.segmented)
            .tint(Color.appBlue)

            Text(L10n.t("只决定登录页和官方已购网页入口；已购页始终同时检查两边。"))
                .font(.system(size: 13))
                .foregroundStyle(Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
    }

    private var languagePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t("应用语言"))
                .font(.system(size: 16))
                .foregroundStyle(Color.black)

            Picker(L10n.t("应用语言"), selection: $appLanguageRaw) {
                ForEach(AppLanguage.allCases) { language in
                    Text(language.displayName).tag(language.rawValue)
                }
            }
            .pickerStyle(.segmented)
            .tint(Color.appBlue)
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
