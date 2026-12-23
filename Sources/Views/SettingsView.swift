import Foundation
import SwiftUI
import WebKit

struct SettingsView: View {
    private enum WebSheet: String, Identifiable {
        case login
        case officialSite

        var id: String { rawValue }
    }

    @AppStorage("preferredOfficialSite") private var selectedServiceRaw = "dmm"
    @AppStorage("appLanguage") private var appLanguageRaw = AppLanguage.simplifiedChinese.rawValue
    @EnvironmentObject private var store: LibraryStore

    @State private var activeWebSheet: WebSheet?
    @State private var accountLoginID = ""
    @State private var accountPassword = ""
    @State private var accountMessage = ""
    @State private var showClearCacheConfirm = false
    @State private var cacheMessage = ""

    private var selectedService: DMMService {
        DMMService(rawValue: selectedServiceRaw) ?? .dmm
    }

    private var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
        return "\(version) (\(build))"
    }

    private func clearWebCache() {
        let cacheTypes: Set<String> = [
            WKWebsiteDataTypeMemoryCache,
            WKWebsiteDataTypeDiskCache,
            WKWebsiteDataTypeOfflineWebApplicationCache
        ]
        WKWebsiteDataStore.default().removeData(ofTypes: cacheTypes, modifiedSince: .distantPast) {
            DispatchQueue.main.async {
                cacheMessage = L10n.t("网页缓存已清理；登录 Cookie 与已保存账号未删除。")
            }
        }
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
                        subtitle: L10n.t("打开当前选择的 DMM／FANZA 官方主页")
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
                    "登录在 DMM 官方页面完成。用 DMM 账号登录一次后，DMMO 会经过 DMM 官方跨服务入口同时建立 FANZA 会话，再刷新 DMM TV 与 FANZA动画的已购。这里的「官方站点」只决定「打开 DMM 官方网页」进入 DMM 或 FANZA 的哪个主页，不影响已购、推荐、排行或搜索。只有你在下方主动填写并点「保存账号」时，登录信息才会存入本机 Keychain。",
                    "ログインはDMM公式ページで行います。DMMアカウントで一度ログインすると、DMM公式のサービス間連携を通じてFANZAのセッションも確立し、DMM TVとFANZA動画の購入済みを更新します。「公式サイト」は「DMM公式ページを開く」で開くDMM／FANZAのホームページだけを決めます。保存したアカウントを使う場合のみ、下で入力して「アカウントを保存」を押した情報が端末のKeychainに保存されます。"
                ))

                sectionHeader(L10n.t("保存账号（本机 Keychain）"))
                VStack(alignment: .leading, spacing: 10) {
                    TextField(L10n.t("DMM 登录 ID／邮箱"), text: $accountLoginID)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textContentType(.username)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.sectionBackground))
                    SecureField(L10n.t("DMM 密码"), text: $accountPassword)
                        .textContentType(.password)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.sectionBackground))
                    HStack(spacing: 12) {
                        Button(L10n.t("保存账号")) {
                            if AccountVault.save(loginID: accountLoginID, password: accountPassword) {
                                accountMessage = L10n.t("已保存到本机 Keychain，7 天后自动清除；打开官方登录页会自动填入，仍需点官方登录按钮。")
                                accountPassword = ""
                            } else {
                                accountMessage = L10n.t("保存失败：请填写登录 ID 与密码。")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color.appBlue)

                        Button(L10n.t("清除已保存账号")) {
                            AccountVault.delete()
                            accountLoginID = ""
                            accountPassword = ""
                            accountMessage = L10n.t("已清除保存的账号。")
                        }
                        .buttonStyle(.bordered)
                    }
                    if !accountMessage.isEmpty {
                        Text(accountMessage)
                            .font(.system(size: 13))
                            .foregroundStyle(Color.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                footnote(L10n.t("账号信息只保存在本机 Keychain，不进入应用设置文件或日志。保存满 7×24 小时后会在下次读取或打开登录时自动删除，不自动续期。DMMO 只自动填入 DMM 官方账号页的账号与密码输入框，不自动提交、不绕过验证码或两步验证。"))

                sectionHeader(L10n.t("缓存"))
                Button {
                    showClearCacheConfirm = true
                } label: {
                    actionRow(
                        title: L10n.t("清理网页缓存"),
                        subtitle: L10n.t("只清缓存，不删除登录 Cookie、网站数据或已保存账号")
                    )
                }
                .buttonStyle(.plain)
                if !cacheMessage.isEmpty {
                    footnote(cacheMessage)
                }

                sectionHeader(L10n.t("语言"))
                languagePicker
                footnote(L10n.t("界面语言只影响 DMMO 自己绘制的文字；DMM 官方网页内容由 DMM 决定。"))

                sectionHeader(L10n.t("关于"))
                infoRow(title: L10n.t("版本"), value: versionText)
                footnote(L10n.t("非官方个人网页客户端原型。DMMO 不提供 DRM 解密、真实内容下载或投屏。只有用户主动保存的登录信息才会加密存入本机 Keychain。"))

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
        .confirmationDialog(
            L10n.t("清理网页缓存？"),
            isPresented: $showClearCacheConfirm,
            titleVisibility: .visible
        ) {
            Button(L10n.t("清理缓存")) {
                clearWebCache()
            }
            Button(L10n.t("取消"), role: .cancel) {}
        }
        .onAppear {
            if let saved = AccountVault.load() {
                accountLoginID = saved.loginID
            }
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
                    closesOnLoginSuccess: true,
                    savedAccount: AccountVault.load(),
                    allowsTranslation: false
                )
            case .officialSite:
                DMMWebScreen(
                    title: "\(selectedService.officialSiteName) \(L10n.t("官方网页"))",
                    url: selectedService.officialHomeURL
                )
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
                    Text(service.officialSiteName).tag(service.rawValue)
                }
            }
            .pickerStyle(.segmented)
            .tint(Color.appBlue)

            Text(L10n.t("只决定「打开 DMM 官方网页」前往 DMM 还是 FANZA 的主页；其他界面不受影响。"))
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
