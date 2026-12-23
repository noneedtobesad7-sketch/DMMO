import SwiftUI

struct SettingsScreen: View {
    @ObservedObject var browser: DMMBrowserController

    @AppStorage("selectedService") private var selectedServiceRaw = "dmm"
    @State private var showingLogin = false
    @State private var showingClearConfirmation = false
    @State private var showingClearedAlert = false

    private var selectedService: DMMService {
        DMMService(rawValue: selectedServiceRaw) ?? .dmm
    }

    private var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
        return "\(version) (\(build))"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                sectionHeader("DMMアカウント")
                Button {
                    showingLogin = true
                } label: {
                    actionRow(
                        title: "DMMにログイン",
                        subtitle: "公式ログインページを開きます"
                    )
                }
                .buttonStyle(.plain)
                .accessibilityHint("DMMの公式ログインページを全画面で開きます")

                footnote("ID・パスワードはDMMの公式ページに入力します。DMMOが入力内容を読み取ったり、独自に保存したりすることはありません。")

                sectionHeader("閲覧する公式サイト")
                servicePicker
                footnote("ログイン後、購入済みの動画は各公式サイトのメニューから開いてください。")

                sectionHeader("ブラウザデータ")
                Button {
                    showingClearConfirmation = true
                } label: {
                    actionRow(
                        title: "Cookieとサイトデータを消去",
                        subtitle: "DMMのログイン状態も解除されます"
                    )
                }
                .buttonStyle(.plain)

                footnote("消去すると、DMMO内で保存されていたログインCookieと閲覧データが端末から削除されます。DMMアカウント自体は削除されません。")

                sectionHeader("このアプリについて")
                infoRow(title: "バージョン", value: versionText)
                footnote("DMMOはDMMの公式アプリではなく、DMM／FANZAの公式Webページを表示する個人向けビューアです。配信地域、年齢確認、DRMなどの公式の制限を回避する機能はありません。")

                Color.clear.frame(height: 20)
            }
        }
        .background(Color.white)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Text("設定")
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .appNavigationBar()
        .fullScreenCover(isPresented: $showingLogin, onDismiss: {
            browser.reload()
        }) {
            AccountLoginScreen(service: selectedService)
        }
        .confirmationDialog(
            "サイトデータを消去しますか？",
            isPresented: $showingClearConfirmation,
            titleVisibility: .visible
        ) {
            Button("消去する", role: .destructive) {
                browser.clearWebsiteData()
                showingClearedAlert = true
            }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("DMMのログイン情報を含む、DMMOのCookieとサイトデータをすべて消去します。")
        }
        .alert("サイトデータを消去しました", isPresented: $showingClearedAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("次回はDMM公式ページで再度ログインしてください。")
        }
    }

    private var servicePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("表示するサイト")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Color.textSecondary)

            Picker("表示するサイト", selection: $selectedServiceRaw) {
                ForEach(DMMService.allCases) { service in
                    Text(service.displayName).tag(service.rawValue)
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

            Image(systemName: "chevron.right")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.textSecondary)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 64)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .background(Color.white)
    }

    private func infoRow(title: String, value: String) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 17))
                .foregroundStyle(Color.black)

            Spacer(minLength: 8)

            Text(value)
                .font(.system(size: 16))
                .foregroundStyle(Color.textSecondary)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 56)
        .frame(maxWidth: .infinity, alignment: .leading)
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

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 17, weight: .regular))
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .frame(height: 44)
            .background(Color.sectionBackground)
    }
}
