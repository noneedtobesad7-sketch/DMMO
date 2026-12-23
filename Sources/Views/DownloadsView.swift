import SwiftUI

struct DownloadsView: View {
    @AppStorage("preferredOfficialSite") private var selectedServiceRaw = "dmm"
    @State private var officialPage: OfficialItemPage?

    private var selectedService: DMMService {
        DMMService(rawValue: selectedServiceRaw) ?? .dmm
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: "arrow.down.circle")
                    .font(.system(size: 38, weight: .medium))
                    .foregroundStyle(Color.appBlue)

                Text(L10n.t("离线下载由 DMM 官方 App／官方页面管理。DMMO 不保存真实视频文件。"))
                    .font(.system(size: 16))
                    .foregroundStyle(Color.black)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text(L10n.t("请在「已购」打开作品，在 DMM 官方观看页面使用下载入口。"))
                    .font(.system(size: 14))
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    officialPage = OfficialItemPage(url: selectedService.libraryURL)
                } label: {
                    Text(L10n.t("打开官方已购页面"))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 22)
                        .frame(height: 44)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.appBlue))
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .padding(.horizontal, 28)
            .padding(.top, 64)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.white)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Text(L10n.t("下载"))
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .appNavigationBar()
        .fullScreenCover(item: $officialPage) { page in
            DMMWebScreen(title: L10n.t("DMM 官方已购"), url: page.url)
        }
    }
}
